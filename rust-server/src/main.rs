use axum::body::Body;
use axum::response::Response;
use axum::{Json, RequestExt};
use axum::{
    Router,
    body::Bytes,
    extract::{DefaultBodyLimit, Path, Query, Request, State},
    http::{StatusCode, Uri},
    middleware::Next,
    routing::get,
    routing::post,
};

use chrono;
use http::HeaderMap;
use image::metadata::Orientation;
use image::{self, ImageFormat, ImageReader};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha224};
use std::fs;
use std::str::FromStr;
use web_push::SubscriptionInfo;
use webpage::HTML;
mod content_types;
mod peer_to_peer;
mod video;
mod websocket;
mod websocket_relay;
use futures_util::StreamExt;
use rand::RngExt;
use std::sync::Arc;
use std::sync::Mutex;
use std::sync::OnceLock;
use std::time::Duration;
use std::time::Instant;
use std::time::SystemTime;
use subtle::ConstantTimeEq;
use tokio::io::AsyncWriteExt;

// glibc's malloc raises its mmap threshold each time a large buffer is freed, so later
// uploads and decoded images are carved out of its arenas instead, and those pages are
// never given back. Measured with about 200 uploads of photos and large files: glibc
// held about 1 GB afterwards, even once idle, and in production it had reached 2 GB.
// jemalloc stayed under 300 MB, fell to about 120 MB when idle, and handled the
// uploads in half the time.
#[global_allocator]
static GLOBAL: tikv_jemallocator::Jemalloc = tikv_jemallocator::Jemalloc;

#[tokio::main]
async fn main() {
    // secret.txt should match Env.secretKey
    match fs::read_to_string(SERVER_SECRET_PATH.to_string()) {
        Ok(secret_key) => {
            let state = Arc::new(Mutex::new(AppState {
                secret_key: secret_key.trim().as_bytes().to_vec(),
            }));

            let rooms = websocket::rooms();
            let transfers = peer_to_peer::transfers();

            watch_for_stalls();

            let app = Router::new()
                .route(
                    "/file/internal/embed",
                    post(post_embed).options(options_endpoint),
                )
                .route(
                    "/file/internal/upload-backup/{filename}",
                    post(post_backup_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/internal/regenerate-server-secret",
                    post(regenerate_server_secret_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/upload",
                    post(upload_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/upload-encrypted",
                    post(upload_encrypted_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/internal/upload-url",
                    post(upload_url_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/internal/push-notification",
                    post(push_notification_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/internal/delete-files",
                    post(delete_files_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/internal/custom-request",
                    post(custom_request_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/recording-upload",
                    post(recording_upload_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/recording-upload-finished",
                    post(recording_upload_finished_endpoint).options(options_endpoint),
                )
                .route(
                    "/file/p2p/{transfer_id}",
                    get(peer_to_peer::download_endpoint)
                        .post(peer_to_peer::upload_endpoint)
                        .options(options_endpoint),
                )
                .route("/file/time", get(time_endpoint))
                .route("/file/favicon/{host}", get(favicon_endpoint))
                .route(
                    "/file/discord-sticker/{sticker_id}",
                    get(discord_sticker_endpoint).options(options_endpoint),
                )
                .route("/file/internal/vapid", get(vapid_endpoint))
                .route("/file/websocket/{room_id}", get(websocket::room_endpoint))
                .route(
                    "/file/websocket-relay",
                    get(websocket_relay::relay_endpoint),
                )
                .route("/file/{content_type}/{filename}", get(get_file_endpoint))
                .route("/file/t/{filename}", get(get_file_thumbnail_endpoint))
                .layer(axum::Extension(rooms))
                .layer(axum::Extension(transfers))
                .layer(DefaultBodyLimit::max(MAX_UPLOAD_BYTES))
                .layer(axum::middleware::from_fn_with_state(
                    state.clone(),
                    require_internal_secret,
                ))
                .layer(axum::middleware::from_fn(require_allowed_origin))
                .layer(axum::middleware::from_fn(log_slow_requests))
                .fallback(fallback)
                .with_state(state);

            match tokio::net::TcpListener::bind("0.0.0.0:3000").await {
                Ok(listener) => {
                    let _ = axum::serve(listener, app).await;
                }
                Err(error) => {
                    println!("Server didn't start: {error}");
                }
            };
        }
        Err(error) => {
            println!("Server didn't start due to {SERVER_SECRET_PATH} not getting loaded: {error}");
        }
    }
}

const SERVER_SECRET_PATH: &str = "./var/lib/atchat/secret.txt";

// How large a body an endpoint that collects one into memory may have. A body over the limit
// is rejected with 413 rather than being read. The backup upload is not one of those endpoints:
// it writes its body out as the body arrives, so there is no size it has to fit inside and
// nothing here for a limit to apply to.
const MAX_UPLOAD_BYTES: usize = 100 * 1024 * 1024;

#[derive(Clone)]
pub struct AppState {
    pub secret_key: Vec<u8>,
}

// How long a request can take before it is written to the journal.
const SLOW_REQUEST: Duration = Duration::from_secs(3);

// The time is kept by something that is dropped, rather than taken after the handler
// returns, so a request that is given up on is still logged. When nginx stops waiting
// the connection is closed and the handler is dropped partway, and those are the
// requests most worth seeing.
struct RequestTimer {
    method: http::Method,
    path: String,
    started: Instant,
    status: Option<StatusCode>,
}

impl Drop for RequestTimer {
    fn drop(&mut self) {
        let elapsed = self.started.elapsed();
        if elapsed >= SLOW_REQUEST {
            match self.status {
                Some(status) => println!(
                    "Slow request: {} {} answered {status} after {elapsed:?}",
                    self.method, self.path
                ),
                None => println!(
                    "Slow request: {} {} was abandoned after {elapsed:?} without an answer",
                    self.method, self.path
                ),
            }
        }
    }
}

async fn log_slow_requests(req: Request, next: Next) -> Response<Body> {
    let mut timer = RequestTimer {
        method: req.method().clone(),
        path: req.uri().path().to_owned(),
        started: Instant::now(),
        status: None,
    };
    let response = next.run(req).await;
    timer.status = Some(response.status());
    response
}

const STALL_CHECK_INTERVAL: Duration = Duration::from_secs(1);
const STALL_THRESHOLD: Duration = Duration::from_millis(250);

// Every request is handled on a handful of worker threads, one per core. Anything that
// blocks one of them (a file read on the bucket mount, decoding a large image) holds up
// every request queued behind it, images and Discord calls alike. A timer that fires
// late is the sign of that happening, and is logged with how late it was.
fn watch_for_stalls() {
    tokio::spawn(async {
        loop {
            let started = Instant::now();
            tokio::time::sleep(STALL_CHECK_INTERVAL).await;
            let late = started.elapsed().saturating_sub(STALL_CHECK_INTERVAL);
            if late >= STALL_THRESHOLD {
                println!("Worker threads stalled: a timer fired {late:?} late");
            }
        }
    });
}

// One client for every outgoing request, so connections (and their TLS handshakes) to
// Discord and Lamdera are reused instead of made fresh for each request. Nothing had a
// timeout before, so a request that never got an answer held its caller forever.
pub fn http_client() -> reqwest::Client {
    static CLIENT: OnceLock<reqwest::Client> = OnceLock::new();
    CLIENT
        .get_or_init(|| {
            reqwest::Client::builder()
                .connect_timeout(Duration::from_secs(10))
                .timeout(Duration::from_secs(30))
                .build()
                .unwrap_or_default()
        })
        .clone()
}

async fn require_internal_secret(
    State(state): State<Arc<Mutex<AppState>>>,
    req: Request,
    next: Next,
) -> Response<Body> {
    let path = req.uri().path();

    if path.to_string().starts_with("/file/internal/")
        && (req.method() != axum::http::Method::OPTIONS)
    {
        let provided = req
            .headers()
            .get("x-secret-key")
            .and_then(|v| v.to_str().ok());

        match provided {
            Some(token) => {
                let authorized = token
                    .as_bytes()
                    .to_vec()
                    .ct_eq(&state.lock().unwrap().secret_key)
                    .into();
                if authorized {
                    next.run(req).await
                } else {
                    Response::builder()
                        .status(StatusCode::FORBIDDEN)
                        .body(Body::from("Invalid secret key"))
                        .unwrap()
                }
            }
            None => Response::builder()
                .status(StatusCode::FORBIDDEN)
                .body(Body::from("Missing x-secret-key"))
                .unwrap(),
        }
    } else {
        next.run(req).await
    }
}

/// Now that the `sid` cookie is what authorises an upload, the browser attaches
/// it to any request a third party site makes to us as well. CORS on its own is
/// not enough to stop that: a POST with a `text/plain` body is not preflighted,
/// so the request is sent and only the response is withheld — by which time the
/// file has been uploaded. Checking `Origin` rejects it before any work happens.
///
/// A request with no `Origin` at all did not come from a browser, so there is no
/// ambient cookie for it to have abused, and it is left alone.
async fn require_allowed_origin(req: Request, next: Next) -> Response<Body> {
    match req.headers().get("origin").and_then(|v| v.to_str().ok()) {
        Some(origin) if origin != allowed_origin() => Response::builder()
            .status(StatusCode::FORBIDDEN)
            .body(Body::from("Origin not allowed"))
            .unwrap(),
        _ => next.run(req).await,
    }
}

async fn options_endpoint() -> Response<String> {
    response_with_headers(StatusCode::OK, String::from("OK"))
}

fn filepath(hash: &str) -> String {
    format!("./var/lib/atchat/storage/{hash}")
}

fn thumbnail_filepath(hash: &str) -> String {
    format!("./var/lib/atchat/storage/{hash}_thumbnail")
}

enum FetchedContent {
    Image(Vec<u8>),
    Html(String),
}

async fn fetch_content(client: &reqwest::Client, url: &str) -> Option<FetchedContent> {
    let response: reqwest::Response = client.get(url).send().await.ok()?;

    // Not every error page says so in its body: a missing YouTube thumbnail comes
    // back as a 404 carrying a real grey placeholder JPEG, which would otherwise
    // be embedded as if it were the video's own frame.
    if !response.status().is_success() {
        return None;
    }

    let is_image = response
        .headers()
        .get(reqwest::header::CONTENT_TYPE)
        .and_then(|v| v.to_str().ok())
        .map(|v| v.trim().to_ascii_lowercase().starts_with("image/"))
        .unwrap_or(false);

    let buf: Vec<u8> = response.bytes().await.ok()?.to_vec();

    if is_image {
        if buf.len() < 10 * 1024 * 1024 {
            Some(FetchedContent::Image(buf))
        } else {
            None
        }
    } else if buf.len() < 1024 * 1024 {
        Some(FetchedContent::Html(
            String::from_utf8_lossy(&buf).into_owned(),
        ))
    } else {
        None
    }
}

async fn fetch_text(client: &reqwest::Client, url: &str) -> Option<String> {
    match fetch_content(client, url).await? {
        FetchedContent::Html(body) => Some(body),
        FetchedContent::Image(_) => None,
    }
}

async fn fetch_image(client: &reqwest::Client, url: &str) -> Option<ImageData> {
    match fetch_content(client, url).await? {
        FetchedContent::Image(bytes) => image_data_from_bytes(url, &bytes),
        FetchedContent::Html(_) => None,
    }
}

fn image_format_name(format: ImageFormat) -> Option<String> {
    match format {
        ImageFormat::Png => Some(String::from("Png")),
        ImageFormat::Jpeg => Some(String::from("Jpeg")),
        ImageFormat::Gif => Some(String::from("Gif")),
        ImageFormat::WebP => Some(String::from("WebP")),
        ImageFormat::Pnm => Some(String::from("Pnm")),
        ImageFormat::Tiff => Some(String::from("Tiff")),
        ImageFormat::Tga => Some(String::from("Tga")),
        ImageFormat::Dds => Some(String::from("Dds")),
        ImageFormat::Bmp => Some(String::from("Bmp")),
        ImageFormat::Ico => Some(String::from("Ico")),
        ImageFormat::Hdr => Some(String::from("Hdr")),
        ImageFormat::OpenExr => Some(String::from("OpenExr")),
        ImageFormat::Farbfeld => Some(String::from("Farbfeld")),
        ImageFormat::Avif => Some(String::from("Avif")),
        ImageFormat::Qoi => Some(String::from("Qoi")),
        _ => None,
    }
}

// Only the header is read. Decoding the whole image to find its size kept a worker
// thread busy for as long as a ten megabyte image takes to decode.
fn image_data_from_bytes(url: &str, bytes: &[u8]) -> Option<ImageData> {
    let reader = ImageReader::new(std::io::Cursor::new(bytes));

    match reader
        .with_guessed_format()
        .map(|a| (a.format(), a.into_dimensions()))
    {
        Ok((Some(format), Ok((width, height)))) => Some(ImageData {
            url: url.to_string(),
            width,
            height,
            format: image_format_name(format),
        }),
        _ => None,
    }
}

// Parse already-fetched HTML without letting a parse failure take down the server.
// The result comes back through a channel rather than join(), which would block the
// worker thread for as long as the parse takes.
async fn parse_html_safe(body: String, url: String) -> Option<HTML> {
    let (sender, receiver) = tokio::sync::oneshot::channel();
    std::thread::Builder::new()
        .stack_size(1024 * 1024 * 1024) // 1 GiB (lazily committed) headroom for recursion
        .spawn(move || {
            let html = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                HTML::from_string(body, Some(url)).ok()
            }))
            .ok()
            .flatten();
            let _ = sender.send(html);
        })
        .ok()?;
    receiver.await.ok().flatten()
}

// Sites that only hand their Opengraph tags to a crawler they recognise. The
// token at the end is what klipy matches on; without it the page is a 403, and
// YouTube answers a bare request with a Google rate limit page instead.
const EMBED_USER_AGENT: &str =
    "Mozilla/5.0 (compatible; at-chat/1.0; +https://at-chat.app) Discordbot/2.0";

fn embed_client() -> Option<reqwest::Client> {
    reqwest::Client::builder()
        .timeout(Duration::from_secs(15))
        .user_agent(EMBED_USER_AGENT)
        .build()
        .ok()
}

/// The video id in a `youtube.com` or `youtu.be` link, in any of the forms the
/// site's own share menu produces.
fn youtube_video_id(url: &str) -> Option<String> {
    let url = reqwest::Url::parse(url).ok()?;

    let video_id = match url.host_str()?.trim_start_matches("www.") {
        "youtu.be" => url.path_segments()?.next()?.to_owned(),
        "youtube.com" | "m.youtube.com" | "music.youtube.com" | "youtube-nocookie.com" => {
            let mut segments = url.path_segments()?;

            match segments.next()? {
                "watch" => url
                    .query_pairs()
                    .find(|(key, _)| key == "v")
                    .map(|(_, value)| value.into_owned())?,
                "shorts" | "live" | "embed" | "v" => segments.next()?.to_owned(),
                _ => return None,
            }
        }
        _ => return None,
    };

    if video_id.is_empty()
        || !video_id
            .chars()
            .all(|char| char.is_ascii_alphanumeric() || char == '-' || char == '_')
    {
        None
    } else {
        Some(video_id)
    }
}

/// The `<user>/status/<id>` part of a link to one of vxTwitter's mirror domains.
fn vx_twitter_status_path(url: &str) -> Option<String> {
    let url = reqwest::Url::parse(url).ok()?;

    match url.host_str()?.trim_start_matches("www.") {
        "fixvx.com" | "vxtwitter.com" | "fixupx.com" | "twittpr.com" => (),
        _ => return None,
    }

    let mut segments = url.path_segments()?;
    let screen_name = segments.next()?;

    if segments.next()? != "status" {
        return None;
    }

    let status_id = segments.next()?;

    if screen_name.is_empty()
        || status_id.is_empty()
        || !status_id.chars().all(|char| char.is_ascii_digit())
    {
        None
    } else {
        Some(format!("{screen_name}/status/{status_id}"))
    }
}

#[derive(Debug, Deserialize)]
struct YoutubeOembed {
    title: Option<String>,
    author_name: Option<String>,
    thumbnail_url: Option<String>,
}

async fn youtube_embed(client: &reqwest::Client, video_id: &str) -> Option<EmbedResponse> {
    // youtube_video_id has already checked that the id is made of url safe
    // characters, so the watch link inside this query string needs no escaping.
    let oembed_url = format!(
        "https://www.youtube.com/oembed?format=json&url=https%3A%2F%2Fwww.youtube.com%2Fwatch%3Fv%3D{video_id}"
    );
    let oembed: YoutubeOembed =
        serde_json::from_str(&fetch_text(client, &oembed_url).await?).ok()?;

    // oEmbed names hqdefault.jpg, which pads a widescreen frame out to 4:3 with
    // black bars. maxresdefault.jpg is the frame itself but only exists for
    // videos uploaded above 720p.
    let image = match fetch_image(
        client,
        &format!("https://i.ytimg.com/vi/{video_id}/maxresdefault.jpg"),
    )
    .await
    {
        Some(image) => Some(image),
        None => match oembed.thumbnail_url {
            Some(thumbnail_url) => fetch_image(client, &thumbnail_url).await,
            None => None,
        },
    };

    Some(EmbedResponse {
        title: oembed.title,
        description: oembed.author_name,
        image,
        created_at: None,
    })
}

#[derive(Debug, Deserialize)]
struct VxTweet {
    text: Option<String>,
    date_epoch: Option<i64>,
    user_name: Option<String>,
    user_screen_name: Option<String>,
    user_profile_image_url: Option<String>,
    media_extended: Option<Vec<VxMedia>>,
}

#[derive(Debug, Deserialize)]
struct VxMedia {
    url: Option<String>,
    thumbnail_url: Option<String>,
}

async fn vx_twitter_embed(client: &reqwest::Client, status_path: &str) -> Option<EmbedResponse> {
    let api_url = format!("https://api.vxtwitter.com/{status_path}");
    let tweet: VxTweet = serde_json::from_str(&fetch_text(client, &api_url).await?).ok()?;

    // A video's own url is an mp4 the image decoder can make nothing of, so take
    // the thumbnail. The author's avatar stands in for a tweet with no media at
    // all, which is what vxTwitter puts in its own preview. The avatar it names
    // is the 48 pixel one every twimg url has a larger sibling of.
    let image_url = tweet
        .media_extended
        .unwrap_or_default()
        .into_iter()
        .find_map(|media| media.thumbnail_url.or(media.url))
        .or_else(|| {
            tweet
                .user_profile_image_url
                .map(|avatar_url| avatar_url.replace("_normal.", "_400x400."))
        });

    let image = match image_url {
        Some(image_url) => fetch_image(client, &image_url).await,
        None => None,
    };

    Some(EmbedResponse {
        title: match (tweet.user_name, tweet.user_screen_name) {
            (Some(user_name), Some(screen_name)) => Some(format!("{user_name} (@{screen_name})")),
            (user_name, screen_name) => user_name.or(screen_name),
        },
        description: tweet.text,
        image,
        created_at: tweet.date_epoch.map(|seconds| seconds * 1000),
    })
}

async fn build_embed(client: &reqwest::Client, url: &str) -> Option<EmbedResponse> {
    // The watch page is a two megabyte document, most of it a script inside the
    // head, that Google only serves to crawlers it recognises. oEmbed answers
    // with a few hundred bytes and no gatekeeping.
    if let Some(video_id) = youtube_video_id(url) {
        return youtube_embed(client, &video_id).await;
    }

    // vxTwitter matches the user agent against a fixed list of crawlers and sends
    // everyone else a stub page that meta refreshes to x.com, so its own API is
    // the only thing that answers with the tweet.
    if let Some(status_path) = vx_twitter_status_path(url) {
        return vx_twitter_embed(client, &status_path).await;
    }

    let html = match fetch_content(client, url).await? {
        // The link points straight at an image: skip HTML parsing entirely and
        // build the embed from the image itself.
        FetchedContent::Image(bytes) => {
            return Some(EmbedResponse {
                title: None,
                description: None,
                image: image_data_from_bytes(url, &bytes),
                created_at: None,
            });
        }
        FetchedContent::Html(body) => parse_html_safe(body, url.to_string()).await?,
    };

    // Follow a single meta-refresh redirect, matching the previous behaviour.
    let html = match (html.meta.len(), html.meta.get("refresh")) {
        (1, Some(refresh)) => {
            let redirect_url = refresh.split('=').skip(1).collect::<Vec<_>>().join("=");
            match fetch_content(client, &redirect_url).await {
                Some(FetchedContent::Html(body)) => {
                    parse_html_safe(body, redirect_url).await.unwrap_or(html)
                }
                _ => html,
            }
        }
        _ => html,
    };

    // vxTwitter writes an empty og:image for a tweet without media, and plenty of
    // sites fill in only the twitter: half of the pair.
    let image_url = [html.meta.get("og:image"), html.meta.get("twitter:image")]
        .into_iter()
        .flatten()
        .find(|image_url| !image_url.is_empty());

    let image = match image_url {
        Some(image_url) => fetch_image(client, image_url).await,
        None => None,
    };

    Some(EmbedResponse {
        title: html
            .meta
            .get("og:title")
            .or_else(|| html.meta.get("twitter:title"))
            .cloned(),
        description: html
            .meta
            .get("og:description")
            .or_else(|| html.meta.get("twitter:description"))
            .cloned(),
        image,
        created_at: html
            .meta
            .get("article:published_time")
            .and_then(|text| chrono::DateTime::parse_from_rfc3339(text).ok())
            .map(|date| date.timestamp_millis()),
    })
}

async fn post_embed(Json(EmbedRequest { url }): Json<EmbedRequest>) -> Response<String> {
    let empty = EmbedResponse {
        title: None,
        description: None,
        image: None,
        created_at: None,
    };

    let response = match embed_client() {
        Some(client) => build_embed(&client, &url).await.unwrap_or(empty),
        None => empty,
    };

    response_with_headers(
        StatusCode::OK,
        serde_json::to_string::<EmbedResponse>(&response).unwrap(),
    )
}

const RECORDINGS_PATH: &str = "./var/lib/atchat/recordings";

/// Which file a piece of a call recording belongs to, and where in it the piece goes.
#[derive(Deserialize, Serialize, Clone)]
#[serde(rename_all = "camelCase")]
struct RecordingFile {
    recording_id: String,
    name: String,
    started_at: i64,
    ended_at: i64,
    size: u64,
}

// Not built on RecordingFile with serde(flatten), since flattened query parameters all come
// through as strings and the numbers then fail to parse.
#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct RecordingUploadQuery {
    recording_id: String,
    name: String,
    started_at: i64,
    ended_at: i64,
    size: u64,
    offset: u64,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RecordingUploadRequest {
    session_id: String,
    file: RecordingFile,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RecordingUploadedRequest {
    user_id: u64,
    file: RecordingFile,
    uploaded: u64,
}

// The recording id and file name end up in a path, so nothing that could step outside the
// recordings directory gets through. The backend checks the file name the same way.
fn is_valid_recording_id(recording_id: &str) -> bool {
    !recording_id.is_empty()
        && recording_id.len() <= 100
        && recording_id
            .chars()
            .all(|x| x.is_ascii_lowercase() || x.is_ascii_digit() || x == '-')
}

fn is_valid_recording_file_name(name: &str) -> bool {
    name.chars().count() <= 200
        && ["VIDEO_", "SCREEN_", "AUDIO_"]
            .iter()
            .any(|prefix| name.starts_with(prefix))
        && [".mp4", ".wav"].iter().any(|suffix| name.ends_with(suffix))
        && !name
            .chars()
            .any(|x| "/\\:*?\"<>|".contains(x) || (x as u32) < 32)
}

/// One piece of a call recording, uploaded by the person who recorded it once they've
/// left the call. Files are gigabytes long, so they arrive a piece at a time, each saying
/// where in the file it goes. A piece that doesn't start where the file on disk ends is
/// turned away with how much is on disk, which is how an upload that was cut off finds
/// out where to carry on from.
async fn recording_upload_endpoint(
    State(state): State<Arc<Mutex<AppState>>>,
    Query(query): Query<RecordingUploadQuery>,
    request: Request,
) -> Response<String> {
    let secret_key: Vec<u8> = state.lock().unwrap().secret_key.clone();
    let recording_file = RecordingFile {
        recording_id: query.recording_id,
        name: query.name,
        started_at: query.started_at,
        ended_at: query.ended_at,
        size: query.size,
    };

    if !is_valid_recording_id(&recording_file.recording_id)
        || !is_valid_recording_file_name(&recording_file.name)
    {
        return response_with_headers(StatusCode::BAD_REQUEST, "Invalid file");
    }

    let user_id: u64 = match session_id_from_cookie(request.headers()) {
        Some(session_id) => {
            match recording_uploader(&secret_key, &session_id, &recording_file).await {
                Some(user_id) => user_id,
                None => {
                    return response_with_headers(StatusCode::UNAUTHORIZED, "Invalid permissions");
                }
            }
        }
        None => {
            return response_with_headers(StatusCode::UNAUTHORIZED, "Invalid permissions");
        }
    };

    let bytes: Bytes = match request.extract::<Bytes, _>().await {
        Ok(bytes) => bytes,
        Err(_) => {
            return response_with_headers(StatusCode::BAD_REQUEST, "The upload didn't arrive");
        }
    };

    let directory = format!(
        "{RECORDINGS_PATH}/{}/{user_id}",
        recording_file.recording_id
    );
    if tokio::fs::create_dir_all(&directory).await.is_err() {
        return response_with_headers(StatusCode::INTERNAL_SERVER_ERROR, "Internal error");
    }

    let path = format!("{directory}/{}", recording_file.name);
    let mut file = match tokio::fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(&path)
        .await
    {
        Ok(file) => file,
        Err(_) => {
            return response_with_headers(StatusCode::INTERNAL_SERVER_ERROR, "Internal error");
        }
    };

    let on_disk: u64 = match file.metadata().await {
        Ok(metadata) => metadata.len(),
        Err(_) => {
            return response_with_headers(StatusCode::INTERNAL_SERVER_ERROR, "Internal error");
        }
    };

    if query.offset != on_disk {
        return response_with_headers(StatusCode::CONFLICT, on_disk.to_string());
    }

    let uploaded: u64 = on_disk + bytes.len() as u64;

    if uploaded > recording_file.size {
        return response_with_headers(StatusCode::BAD_REQUEST, "More than the file's size");
    }

    if file.write_all(&bytes).await.is_err() || file.sync_data().await.is_err() {
        // A piece that was only partly written leaves the file longer than any piece
        // boundary, and the next attempt is told where it ends and carries on from there.
        return response_with_headers(StatusCode::INTERNAL_SERVER_ERROR, "Internal error");
    }

    // The browser deletes its copy once it hears the whole file is here, so it mustn't hear
    // that until the backend knows too. If telling the backend fails, the browser sends the
    // piece again, is told it's already here, and then sends an empty piece at the end of the
    // file, which gets the backend told again.
    let told_backend: bool = http_client()
        .post(rpc_url("recording-uploaded"))
        .header("Content-Type", "text/plain")
        .header(
            "x-secret-key",
            String::from_utf8_lossy(&secret_key).as_ref(),
        )
        .body(
            serde_json::to_string(&RecordingUploadedRequest {
                user_id,
                file: recording_file,
                uploaded,
            })
            .unwrap_or_default(),
        )
        .send()
        .await
        .and_then(|response| response.error_for_status())
        .is_ok();

    if told_backend {
        response_with_headers(StatusCode::OK, uploaded.to_string())
    } else {
        response_with_headers(StatusCode::INTERNAL_SERVER_ERROR, "Internal error")
    }
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RecordingUploadFinishedRequest {
    session_id: String,
    recording_id: String,
}

/// What the backend says to do once someone has finished uploading their part of a
/// recording.
#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct RecordingUploadFinishedResponse {
    has_new_files: bool,
    is_everyone_finished: bool,
    file_count: u64,
    files: Vec<ZipFile>,
}

/// A file that's all here, and what it's called in the zip.
#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ZipFile {
    user_id: u64,
    name: String,
    download_name: String,
    size: u64,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RecordingZipBuiltRequest {
    recording_id: String,
    zip: RecordingZip,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct RecordingZip {
    file_hash: String,
    size: u64,
    file_count: u64,
}

// Zips are gigabytes long, so only one is made at a time. It also means a zip that's
// made after another one always has at least as many files in it.
static RECORDING_ZIP_LOCK: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

/// Told by someone's device once it has uploaded everything it recorded. The recording's
/// zip is made again with their files in it, and stored with the other uploaded files so
/// it's downloaded like any of them. Once everyone in the recording has finished, the files
/// it was made from aren't needed any more.
async fn recording_upload_finished_endpoint(
    State(state): State<Arc<Mutex<AppState>>>,
    Query(query): Query<RecordingUploadFinishedQuery>,
    headers: HeaderMap,
) -> Response<String> {
    if !is_valid_recording_id(&query.recording_id) {
        return response_with_headers(StatusCode::BAD_REQUEST, "Invalid recording");
    }
    let secret_key: Vec<u8> = state.lock().unwrap().secret_key.clone();
    let finished = match session_id_from_cookie(&headers) {
        Some(session_id) => {
            recording_upload_finished(&secret_key, session_id, &query.recording_id).await
        }
        None => None,
    };
    match finished {
        Some(finished2) => {
            tokio::spawn(async move {
                let _lock = RECORDING_ZIP_LOCK.lock().await;
                if finished2.has_new_files {
                    match build_recording_zip(&query.recording_id, finished2.files).await {
                        Ok((file_hash, size)) => {
                            let _ = tell_recording_zip_built(
                                &secret_key,
                                RecordingZipBuiltRequest {
                                    recording_id: query.recording_id.clone(),
                                    zip: RecordingZip {
                                        file_hash,
                                        size,
                                        file_count: finished2.file_count,
                                    },
                                },
                            )
                            .await;
                        }
                        Err(error) => {
                            println!(
                                "Making the zip for recording {} failed: {error}",
                                query.recording_id
                            );
                            return;
                        }
                    }
                }
                if finished2.is_everyone_finished {
                    let _ = tokio::fs::remove_dir_all(format!(
                        "{RECORDINGS_PATH}/{}",
                        query.recording_id
                    ))
                    .await;
                }
            });
            response_with_headers(StatusCode::OK, "OK")
        }
        None => response_with_headers(StatusCode::UNAUTHORIZED, "Invalid permissions"),
    }
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct RecordingUploadFinishedQuery {
    recording_id: String,
}

async fn recording_upload_finished(
    secret_key: &[u8],
    session_id: String,
    recording_id: &str,
) -> Option<RecordingUploadFinishedResponse> {
    let response = http_client()
        .post(rpc_url("recording-upload-finished"))
        .header("Content-Type", "application/json")
        .header("x-secret-key", String::from_utf8_lossy(secret_key).as_ref())
        .body(
            serde_json::to_string(&RecordingUploadFinishedRequest {
                session_id,
                recording_id: recording_id.to_owned(),
            })
            .ok()?,
        )
        .send()
        .await
        .ok()?
        .error_for_status()
        .ok()?;

    let mut finished: RecordingUploadFinishedResponse =
        serde_json::from_str(&response.text().await.ok()?).ok()?;
    finished.files.retain(|file| {
        is_valid_recording_file_name(&file.name)
            && is_valid_recording_file_name(&file.download_name)
    });
    Some(finished)
}

async fn tell_recording_zip_built(
    secret_key: &[u8],
    request: RecordingZipBuiltRequest,
) -> Option<()> {
    http_client()
        .post(rpc_url("recording-zip-built"))
        .header("Content-Type", "text/plain")
        .header("x-secret-key", String::from_utf8_lossy(secret_key).as_ref())
        .body(serde_json::to_string(&request).ok()?)
        .send()
        .await
        .ok()?
        .error_for_status()
        .ok()?;
    Some(())
}

/// Writes the zip next to the files it's made from, since storage might be somewhere
/// that's slow to write a piece at a time, and then moves it to storage under its hash.
/// Gives back its hash and size.
async fn build_recording_zip(
    recording_id: &str,
    files: Vec<ZipFile>,
) -> std::io::Result<(String, u64)> {
    let mut entries: Vec<(ZipFile, tokio::fs::File)> = Vec::new();
    for file in files {
        let path = format!(
            "{RECORDINGS_PATH}/{recording_id}/{}/{}",
            file.user_id, file.name
        );
        if let Ok(opened) = tokio::fs::File::open(path).await {
            entries.push((file, opened));
        }
    }

    let temporary_path = format!("{RECORDINGS_PATH}/{recording_id}/recording.zip");
    let mut writer = HashingWriter {
        inner: tokio::fs::File::create(&temporary_path).await?,
        hasher: Sha224::new(),
        written: 0,
    };
    write_zip(&mut writer, entries).await?;
    let hash = base64_encode(&writer.hasher.finalize());
    let size = writer.written;

    let path = filepath(&hash);
    if !tokio::fs::try_exists(&path).await.unwrap_or(false)
        && tokio::fs::rename(&temporary_path, &path).await.is_err()
    {
        // Storage can be on another file system, which a file can't be renamed onto.
        tokio::fs::copy(&temporary_path, &path).await?;
    }
    let _ = tokio::fs::remove_file(&temporary_path).await;
    Ok((hash, size))
}

/// Passes everything written on to `inner`, and keeps a hash of it as it goes.
struct HashingWriter<W> {
    inner: W,
    hasher: Sha224,
    written: u64,
}

impl<W: tokio::io::AsyncWrite + Unpin> tokio::io::AsyncWrite for HashingWriter<W> {
    fn poll_write(
        mut self: std::pin::Pin<&mut Self>,
        context: &mut std::task::Context<'_>,
        buffer: &[u8],
    ) -> std::task::Poll<std::io::Result<usize>> {
        let result = std::pin::Pin::new(&mut self.inner).poll_write(context, buffer);
        if let std::task::Poll::Ready(Ok(written)) = result {
            self.hasher.update(&buffer[..written]);
            self.written += written as u64;
        }
        result
    }

    fn poll_flush(
        mut self: std::pin::Pin<&mut Self>,
        context: &mut std::task::Context<'_>,
    ) -> std::task::Poll<std::io::Result<()>> {
        std::pin::Pin::new(&mut self.inner).poll_flush(context)
    }

    fn poll_shutdown(
        mut self: std::pin::Pin<&mut Self>,
        context: &mut std::task::Context<'_>,
    ) -> std::task::Poll<std::io::Result<()>> {
        std::pin::Pin::new(&mut self.inner).poll_shutdown(context)
    }
}

// Streams something written elsewhere, a piece at a time, so a file gigabytes long never
// has to be in memory all at once.
fn reader_body(
    reader: impl tokio::io::AsyncRead + Unpin + Send + 'static,
    sending: Sending,
) -> Body {
    Body::from_stream(futures_util::stream::unfold(
        (reader, sending),
        |(mut reader, mut sending)| async move {
            let mut buffer = vec![0u8; 256 * 1024];
            match tokio::io::AsyncReadExt::read(&mut reader, &mut buffer).await {
                Ok(0) => {
                    sending.finish();
                    None
                }
                Ok(read) => {
                    buffer.truncate(read);
                    sending.sent += read as u64;
                    // The last piece is usually the last one asked for, since the length
                    // was sent up front.
                    sending.finished = sending.sent >= sending.end;
                    Some((
                        Ok::<Bytes, std::io::Error>(Bytes::from(buffer)),
                        (reader, sending),
                    ))
                }
                Err(error) => {
                    println!(
                        "Sending {} failed after {} of {} bytes: {error}",
                        sending.path, sending.sent, sending.size
                    );
                    sending.finished = true;
                    Some((Err(error), (reader, sending)))
                }
            }
        },
    ))
}

// A long download that stops partway is otherwise invisible, since the request was answered
// long before. Dropped before the end means the other side hung up.
struct Sending {
    path: String,
    size: u64,
    // Where in the file this response stops, which is the size unless a range was asked for.
    end: u64,
    sent: u64,
    started: Instant,
    finished: bool,
}

impl Sending {
    fn finish(mut self) {
        self.finished = true;
    }
}

impl Drop for Sending {
    fn drop(&mut self) {
        if !self.finished {
            println!(
                "Sending {} stopped after {} of {} bytes and {:?}, the connection closed",
                self.path,
                self.sent,
                self.size,
                self.started.elapsed()
            );
        }
    }
}

const ZIP_U32_MAX: u64 = 0xFFFF_FFFF;
// Dates before 1980 can't be written, and the time each file was recorded is in its name
// anyway.
const ZIP_DOS_DATE: u16 = (1 << 5) | 1;
// The size and checksum come after the file, and the name is UTF-8.
const ZIP_FLAGS: u16 = 0x0008 | 0x0800;

struct ZipEntry {
    name: Vec<u8>,
    crc: u32,
    size: u64,
    offset: u64,
}

impl ZipEntry {
    fn is_zip64(&self) -> bool {
        self.size >= ZIP_U32_MAX || self.offset >= ZIP_U32_MAX
    }
}

// Laid out the way Go's archive/zip writes a zip it streams: each file's size and checksum
// come after it in a data descriptor, and zip64 records are only used for a file or an
// offset too big for the 32 bit ones.
async fn write_zip(
    writer: &mut (impl tokio::io::AsyncWrite + Unpin),
    files: Vec<(ZipFile, tokio::fs::File)>,
) -> std::io::Result<()> {
    let mut written: u64 = 0;
    let mut entries: Vec<ZipEntry> = Vec::new();

    for (file, mut opened) in files {
        let name: Vec<u8> = file.download_name.clone().into_bytes();
        let offset = written;

        let mut header: Vec<u8> = Vec::new();
        header.extend_from_slice(&0x04034b50u32.to_le_bytes());
        header.extend_from_slice(
            &(if file.size >= ZIP_U32_MAX {
                45u16
            } else {
                20u16
            })
            .to_le_bytes(),
        );
        header.extend_from_slice(&ZIP_FLAGS.to_le_bytes());
        header.extend_from_slice(&0u16.to_le_bytes());
        header.extend_from_slice(&0u16.to_le_bytes());
        header.extend_from_slice(&ZIP_DOS_DATE.to_le_bytes());
        header.extend_from_slice(&0u32.to_le_bytes());
        header.extend_from_slice(&0u32.to_le_bytes());
        header.extend_from_slice(&0u32.to_le_bytes());
        header.extend_from_slice(&(name.len() as u16).to_le_bytes());
        header.extend_from_slice(&0u16.to_le_bytes());
        header.extend_from_slice(&name);
        writer.write_all(&header).await?;
        written += header.len() as u64;

        let mut hasher = crc32fast::Hasher::new();
        let mut size: u64 = 0;
        let mut buffer = vec![0u8; 256 * 1024];
        loop {
            let read = tokio::io::AsyncReadExt::read(&mut opened, &mut buffer).await?;
            if read == 0 || size >= file.size {
                break;
            }
            let read2 = read.min((file.size - size) as usize);
            hasher.update(&buffer[..read2]);
            writer.write_all(&buffer[..read2]).await?;
            size += read2 as u64;
        }
        written += size;

        let entry = ZipEntry {
            name,
            crc: hasher.finalize(),
            size,
            offset,
        };

        let mut descriptor: Vec<u8> = Vec::new();
        descriptor.extend_from_slice(&0x08074b50u32.to_le_bytes());
        descriptor.extend_from_slice(&entry.crc.to_le_bytes());
        if entry.size >= ZIP_U32_MAX {
            descriptor.extend_from_slice(&entry.size.to_le_bytes());
            descriptor.extend_from_slice(&entry.size.to_le_bytes());
        } else {
            descriptor.extend_from_slice(&(entry.size as u32).to_le_bytes());
            descriptor.extend_from_slice(&(entry.size as u32).to_le_bytes());
        }
        writer.write_all(&descriptor).await?;
        written += descriptor.len() as u64;

        entries.push(entry);
    }

    let directory_start = written;
    let directory: Vec<u8> = zip_central_directory(&entries);
    let end: Vec<u8> = zip_end(
        entries.len() as u64,
        directory.len() as u64,
        directory_start,
    );
    writer.write_all(&directory).await?;
    writer.write_all(&end).await?;
    writer.shutdown().await
}

fn zip_central_directory(entries: &[ZipEntry]) -> Vec<u8> {
    let mut directory: Vec<u8> = Vec::new();
    for entry in entries {
        let version: u16 = if entry.is_zip64() { 45 } else { 20 };
        directory.extend_from_slice(&0x02014b50u32.to_le_bytes());
        directory.extend_from_slice(&version.to_le_bytes());
        directory.extend_from_slice(&version.to_le_bytes());
        directory.extend_from_slice(&ZIP_FLAGS.to_le_bytes());
        directory.extend_from_slice(&0u16.to_le_bytes());
        directory.extend_from_slice(&0u16.to_le_bytes());
        directory.extend_from_slice(&ZIP_DOS_DATE.to_le_bytes());
        directory.extend_from_slice(&entry.crc.to_le_bytes());
        let mut extra: Vec<u8> = Vec::new();
        if entry.is_zip64() {
            directory.extend_from_slice(&(ZIP_U32_MAX as u32).to_le_bytes());
            directory.extend_from_slice(&(ZIP_U32_MAX as u32).to_le_bytes());
            extra.extend_from_slice(&0x0001u16.to_le_bytes());
            extra.extend_from_slice(&24u16.to_le_bytes());
            extra.extend_from_slice(&entry.size.to_le_bytes());
            extra.extend_from_slice(&entry.size.to_le_bytes());
            extra.extend_from_slice(&entry.offset.to_le_bytes());
        } else {
            directory.extend_from_slice(&(entry.size as u32).to_le_bytes());
            directory.extend_from_slice(&(entry.size as u32).to_le_bytes());
        }
        directory.extend_from_slice(&(entry.name.len() as u16).to_le_bytes());
        directory.extend_from_slice(&(extra.len() as u16).to_le_bytes());
        directory.extend_from_slice(&0u16.to_le_bytes());
        directory.extend_from_slice(&0u16.to_le_bytes());
        directory.extend_from_slice(&0u16.to_le_bytes());
        directory.extend_from_slice(&0u32.to_le_bytes());
        directory.extend_from_slice(&(entry.offset.min(ZIP_U32_MAX) as u32).to_le_bytes());
        directory.extend_from_slice(&entry.name);
        directory.extend_from_slice(&extra);
    }
    directory
}

fn zip_end(records: u64, directory_size: u64, directory_start: u64) -> Vec<u8> {
    let mut end: Vec<u8> = Vec::new();
    let needs_zip64_end =
        records >= 0xFFFF || directory_size >= ZIP_U32_MAX || directory_start >= ZIP_U32_MAX;
    if needs_zip64_end {
        let zip64_end_offset = directory_start + directory_size;
        end.extend_from_slice(&0x06064b50u32.to_le_bytes());
        end.extend_from_slice(&44u64.to_le_bytes());
        end.extend_from_slice(&45u16.to_le_bytes());
        end.extend_from_slice(&45u16.to_le_bytes());
        end.extend_from_slice(&0u32.to_le_bytes());
        end.extend_from_slice(&0u32.to_le_bytes());
        end.extend_from_slice(&records.to_le_bytes());
        end.extend_from_slice(&records.to_le_bytes());
        end.extend_from_slice(&directory_size.to_le_bytes());
        end.extend_from_slice(&directory_start.to_le_bytes());
        end.extend_from_slice(&0x07064b50u32.to_le_bytes());
        end.extend_from_slice(&0u32.to_le_bytes());
        end.extend_from_slice(&zip64_end_offset.to_le_bytes());
        end.extend_from_slice(&1u32.to_le_bytes());
    }
    end.extend_from_slice(&0x06054b50u32.to_le_bytes());
    end.extend_from_slice(&0u16.to_le_bytes());
    end.extend_from_slice(&0u16.to_le_bytes());
    end.extend_from_slice(&(records.min(0xFFFF) as u16).to_le_bytes());
    end.extend_from_slice(&(records.min(0xFFFF) as u16).to_le_bytes());
    end.extend_from_slice(&(directory_size.min(ZIP_U32_MAX) as u32).to_le_bytes());
    end.extend_from_slice(&(directory_start.min(ZIP_U32_MAX) as u32).to_le_bytes());
    end.extend_from_slice(&0u16.to_le_bytes());

    end
}

/// Asks Lamdera whether this person was in the recording, and who they are, since their
/// files are kept under their user id.
async fn recording_uploader(
    secret_key: &[u8],
    session_id: &str,
    file: &RecordingFile,
) -> Option<u64> {
    let response = http_client()
        .post(rpc_url("recording-upload"))
        .header("Content-Type", "text/plain")
        .header("x-secret-key", String::from_utf8_lossy(secret_key).as_ref())
        .body(
            serde_json::to_string(&RecordingUploadRequest {
                session_id: session_id.to_owned(),
                file: file.clone(),
            })
            .ok()?,
        )
        .send()
        .await
        .ok()?;

    response
        .text()
        .await
        .ok()?
        .strip_prefix("valid,")?
        .parse::<u64>()
        .ok()
}

// Call recordings are made on each person's own device, and their files are lined up
// afterwards by start time. Every device asks this for the time rather than trusting its
// own clock, which can be off by seconds.
async fn time_endpoint() -> Response<String> {
    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|duration| duration.as_millis())
        .unwrap_or(0);
    response_with_headers(StatusCode::OK, now.to_string())
}

async fn vapid_endpoint(_request: Request) -> Response<String> {
    match vapid::Key::generate() {
        Ok(key) => response_with_headers(
            StatusCode::OK,
            format!("{:?},{:?}", key.to_public_raw(), &key.to_private_raw()),
        ),
        Err(_) => response_with_headers(
            StatusCode::BAD_REQUEST,
            String::from("Failed to generate keys"),
        ),
    }
}

fn vec_to_headermap(
    headers: Vec<Header>,
) -> Result<HeaderMap<http::HeaderValue>, Box<dyn std::error::Error>> {
    let mut header_map = HeaderMap::new();

    for header in headers {
        let header_name = http::HeaderName::from_str(&header.key)?;
        let header_value = http::HeaderValue::from_str(&header.value)?;

        header_map.insert(header_name, header_value);
    }

    Ok(header_map)
}

const SERVER_BACKUPS_PATH: &str = "./var/lib/atchat/backups/";
const BUCKET_BACKUPS_PATH: &str = "./var/lib/atchat/storage/backups/";

// A backup is made every 4 hours and is over 100MB, so a month of them is over 20GB. That's
// fine in the bucket, but on the server's own disk it crowds out s3fs, which stages every write
// to the bucket on that disk and starts failing them once less than a tenth of it is free. The
// server's copies only need to cover the last few days.
const SERVER_BACKUP_MAX_AGE: Duration = Duration::from_secs(7 * 24 * 60 * 60);
const BUCKET_BACKUP_MAX_AGE: Duration = Duration::from_secs(30 * 24 * 60 * 60);

fn remove_old_backups(dir: String, max_age: Duration) {
    let now = SystemTime::now();

    match fs::read_dir(&dir) {
        Ok(entries) => {
            for entry in entries {
                match entry {
                    Ok(entry2) => match (entry2.metadata(), entry2.file_name().to_str()) {
                        (Ok(metadata), Some(filename)) => {
                            // created() isn't supported by every filesystem and the bucket mount is
                            // one of the ones it isn't, so asking for it there gave back an error and
                            // nothing was ever cleaned up. A backup is written once and never touched
                            // again, so its modified time says the same thing the created time would.
                            let written_at = metadata.created().or_else(|_| metadata.modified());
                            match (metadata.is_file(), written_at) {
                                (true, Ok(time)) => {
                                    let should_delete = match now.duration_since(time) {
                                        Ok(duration) => {
                                            duration > max_age
                                                && filename.starts_with("backend-export-")
                                        }
                                        Err(_) => false,
                                    };
                                    if should_delete {
                                        let _ = fs::remove_file(entry2.path());
                                    }
                                }
                                _ => {}
                            }
                        }
                        _ => {}
                    },
                    Err(_) => {}
                }
            }
        }
        Err(_) => {}
    }
}

// How much of a backup is held in memory on its way to disk. The body arrives in chunks of a
// few kilobytes, and without something to gather them up each one would be a write of its own,
// which on the bucket means a round trip each.
const BACKUP_WRITE_BUFFER_BYTES: usize = 1024 * 1024;

// s3fs now and then fails to upload a backup with nothing more to say than "Input/output
// error", while the server's copy of the same body is written without trouble. That copy is
// whole, so the bucket gets a couple more goes at it, spaced out in case the bucket or s3fs
// needed a moment. The backend waits up to 30 minutes for an answer, so there is room for this.
const BUCKET_BACKUP_RETRY_DELAYS: [Duration; 2] =
    [Duration::from_secs(30), Duration::from_secs(120)];

enum BackupWrite {
    // The body stopped partway, so neither file holds a backup and neither was kept.
    Incomplete(axum::Error),
    // The body arrived in full. Each destination answers for itself, so one of them being
    // unwritable says nothing about the other.
    Written(Result<(), String>, Result<(), String>),
}

// Taking the body rather than Bytes is what lets the backup go to disk as it arrives: Bytes,
// and every extractor built on it, gathers the whole body up before the handler is called, and
// a backup is far too big for the server to be holding a copy of. It also means the body limit
// the other endpoints are under has nothing to apply to here, which it otherwise would, and a
// backup outgrowing that limit would be refused outright.
async fn post_backup_endpoint(Path(filename): Path<String>, body: Body) -> Response<String> {
    // Nothing is done about the error, since a directory that already exists reports one and a
    // directory that really can't be made reports another when the file inside it is opened.
    let _ = tokio::fs::create_dir(SERVER_BACKUPS_PATH).await;
    let _ = tokio::fs::create_dir(BUCKET_BACKUPS_PATH).await;

    let server_path = String::from(SERVER_BACKUPS_PATH) + &filename;
    let bucket_path = String::from(BUCKET_BACKUPS_PATH) + &filename;

    // Written to both the server's own disk and the bucket to improve the odds that we don't lose all backups
    let written = write_backup(body, &server_path, &bucket_path).await;

    // Clearing out expired backups reads the metadata of every backup still lying around, one
    // file at a time, and on the bucket each of those is a network round trip. The upload it was
    // holding up has no use for the result, so it runs on its own once the backup is safe.
    tokio::task::spawn_blocking(|| {
        remove_old_backups(SERVER_BACKUPS_PATH.to_string(), SERVER_BACKUP_MAX_AGE);
        remove_old_backups(BUCKET_BACKUPS_PATH.to_string(), BUCKET_BACKUP_MAX_AGE);
    });

    match written {
        BackupWrite::Written(Ok(()), Ok(())) => response_with_headers(StatusCode::OK, ""),
        BackupWrite::Written(Err(error), Ok(())) => response_with_headers(
            StatusCode::BAD_REQUEST,
            format!("First write failed\n{error}\n{}", server_disk_space()),
        ),
        BackupWrite::Written(Ok(()), Err(error)) => {
            match retry_bucket_backup(&server_path, &bucket_path, error).await {
                Ok(()) => response_with_headers(StatusCode::OK, ""),
                Err(errors) => response_with_headers(
                    StatusCode::BAD_REQUEST,
                    format!(
                        "Second write failed, {} times\n{}\n{}",
                        errors.len(),
                        errors.join("\n"),
                        server_disk_space()
                    ),
                ),
            }
        }
        BackupWrite::Written(Err(error_a), Err(error_b)) => response_with_headers(
            StatusCode::BAD_REQUEST,
            format!(
                "Both file writes failed\n{error_a}\n{error_b}\n{}",
                server_disk_space()
            ),
        ),
        BackupWrite::Incomplete(error) => response_with_headers(
            StatusCode::BAD_REQUEST,
            format!("The backup didn't arrive in full\n{error:?}"),
        ),
    }
}

// s3fs stages every upload to the bucket on the server's own disk and stops working properly
// once less than a tenth of that disk is free, so a failed bucket write says how full it was.
fn server_disk_space() -> String {
    match rustix::fs::statvfs(SERVER_BACKUPS_PATH) {
        Ok(stats) => {
            let free = stats.f_bavail * stats.f_frsize;
            let total = stats.f_blocks * stats.f_frsize;
            format!(
                "Server disk: {:.1}GB free of {:.1}GB",
                free as f64 / 1e9,
                total as f64 / 1e9
            )
        }
        Err(error) => format!("Couldn't check the server's disk space: {error:?}"),
    }
}

// Each error is kept so the backend's log shows whether the bucket failed the same way every
// time. A bucket that only takes the backup on a later go doesn't fail the backup, but it does
// go in the journal so a bucket that keeps needing it shows up somewhere.
async fn retry_bucket_backup(
    server_path: &str,
    bucket_path: &str,
    first_error: String,
) -> Result<(), Vec<String>> {
    let mut errors = vec![first_error];

    for delay in BUCKET_BACKUP_RETRY_DELAYS {
        tokio::time::sleep(delay).await;

        match copy_backup_to_bucket(server_path, bucket_path).await {
            Ok(()) => {
                println!(
                    "Backup {bucket_path} only reached the bucket on try {}. Earlier errors:\n{}\n{}",
                    errors.len() + 1,
                    errors.join("\n"),
                    server_disk_space()
                );
                return Ok(());
            }
            Err(error) => errors.push(error),
        }
    }

    Err(errors)
}

async fn copy_backup_to_bucket(server_path: &str, bucket_path: &str) -> Result<(), String> {
    let partial_path = format!("{bucket_path}.part");

    let source = tokio::fs::File::open(server_path).await;
    let destination = create_backup_file(&partial_path).await;

    let copied = match (source, destination) {
        (Ok(mut source2), Ok(mut destination2)) => {
            match tokio::io::copy(&mut source2, &mut destination2).await {
                Ok(_) => Ok(destination2),
                Err(error) => Err(format!("Writing failed\n{error:?}")),
            }
        }
        (Err(error), _) => Err(format!("Reading the server's copy failed\n{error:?}")),
        (Ok(_), Err(error)) => Err(error),
    };

    finish_backup_file(copied, &partial_path, bucket_path).await
}

// Writes the body to both paths as it arrives, under a name that says the file isn't finished
// yet, and puts each one where it belongs once all of it is there. An upload that never
// finishes leaves its unfinished files behind if it is dropped rather than reporting an error,
// which is what a client hanging up looks like. They keep the name that says so and are swept
// up by remove_old_backups along with everything else too old to keep.
async fn write_backup(body: Body, path_a: &str, path_b: &str) -> BackupWrite {
    let partial_a = format!("{path_a}.part");
    let partial_b = format!("{path_b}.part");

    let mut file_a = create_backup_file(&partial_a).await;
    let mut file_b = create_backup_file(&partial_b).await;

    let mut chunks = body.into_data_stream();

    while let Some(chunk) = chunks.next().await {
        match chunk {
            Ok(chunk2) => {
                file_a = write_backup_chunk(file_a, &chunk2).await;
                file_b = write_backup_chunk(file_b, &chunk2).await;
            }
            Err(error) => {
                // The name a backup is stored under says it is a whole backup, so leaving half
                // of one behind under that name is worse than having no backup from this run.
                let _ = tokio::fs::remove_file(&partial_a).await;
                let _ = tokio::fs::remove_file(&partial_b).await;
                return BackupWrite::Incomplete(error);
            }
        }
    }

    BackupWrite::Written(
        finish_backup_file(file_a, &partial_a, path_a).await,
        finish_backup_file(file_b, &partial_b, path_b).await,
    )
}

async fn create_backup_file(path: &str) -> Result<tokio::io::BufWriter<tokio::fs::File>, String> {
    match tokio::fs::File::create(path).await {
        Ok(file) => Ok(tokio::io::BufWriter::with_capacity(
            BACKUP_WRITE_BUFFER_BYTES,
            file,
        )),
        Err(error) => Err(format!("Creating the file failed\n{error:?}")),
    }
}

// A file that has already failed to be written stays failed, so the rest of the backup goes to
// whichever destination is still taking it.
async fn write_backup_chunk(
    file: Result<tokio::io::BufWriter<tokio::fs::File>, String>,
    chunk: &[u8],
) -> Result<tokio::io::BufWriter<tokio::fs::File>, String> {
    let mut file2 = file?;
    match file2.write_all(chunk).await {
        Ok(()) => Ok(file2),
        Err(error) => Err(format!("Writing failed\n{error:?}")),
    }
}

// Each step names itself in the error, since an Input/output error from the bucket on its own
// doesn't say whether it was the upload or the rename after it that went wrong.
async fn finish_backup_file(
    file: Result<tokio::io::BufWriter<tokio::fs::File>, String>,
    partial_path: &str,
    path: &str,
) -> Result<(), String> {
    let result = match file {
        Ok(mut file2) => match file2.flush().await {
            // On the bucket this is when s3fs uploads the file. Without it the upload would
            // happen inside the rename, or at close where any error is thrown away.
            Ok(()) => match file2.get_ref().sync_all().await {
                // Renaming is what publishes the backup, and it only happens once every byte of
                // the body has been written, so a file under the name the upload asked for is a
                // whole one.
                Ok(()) => match tokio::fs::rename(partial_path, path).await {
                    Ok(()) => Ok(()),
                    Err(error) => Err(format!("Renaming failed\n{error:?}")),
                },
                Err(error) => Err(format!("Uploading (fsync) failed\n{error:?}")),
            },
            Err(error) => Err(format!("Writing failed\n{error:?}")),
        },
        Err(error) => Err(error),
    };

    if result.is_err() {
        let _ = tokio::fs::remove_file(partial_path).await;
    }

    result
}

async fn regenerate_server_secret_endpoint(state: State<Arc<Mutex<AppState>>>) -> Response<String> {
    let mut rng = rand::rng();
    let random_string: String = (0..64)
        .map(|_| format!("{}", (rng.random_range(0..10))))
        .collect();
    match fs::write(String::from(SERVER_SECRET_PATH), &random_string) {
        Ok(_) => {
            let mut state2 = state.lock().unwrap();
            state2.secret_key = random_string.clone().into();
            response_with_headers(StatusCode::OK, random_string)
        }
        Err(error) => response_with_headers(
            StatusCode::BAD_REQUEST,
            format!("Write failed\n{:?}", error),
        ),
    }
}

// Deletes the files, and their thumbnails, named by a JSON list of hashes. It
// answers straight away and deletes in the background, since storage is the s3fs
// mount and each delete is a round trip to the bucket.
async fn delete_files_endpoint(Json(hashes): Json<Vec<String>>) -> Response<String> {
    tokio::spawn(async move {
        let total = hashes.len();
        let not_deleted = delete_stored_files(hashes).await;

        println!(
            "Finished deleting orphaned files: {} of {} deleted",
            total - not_deleted.len(),
            total
        );

        if !not_deleted.is_empty() {
            println!(
                "Failed to delete {} files, starting with {:?}",
                not_deleted.len(),
                &not_deleted[..not_deleted.len().min(10)]
            );
        }
    });

    response_with_headers(StatusCode::OK, "OK")
}

// Returns the hashes that couldn't be deleted. A file that's already gone counts
// as deleted. The deletes go through tokio::fs to stay off the worker threads, a
// few at a time.
async fn delete_stored_files(hashes: Vec<String>) -> Vec<String> {
    futures_util::stream::iter(hashes)
        .map(|hash| async move {
            let is_deleted = is_valid_hash(&hash)
                && remove_if_present(filepath(&hash)).await
                && remove_if_present(thumbnail_filepath(&hash)).await;
            (hash, is_deleted)
        })
        .buffered(8)
        .filter_map(|(hash, is_deleted)| async move { (!is_deleted).then_some(hash) })
        .collect()
        .await
}

async fn remove_if_present(path: String) -> bool {
    match tokio::fs::remove_file(path).await {
        Ok(()) => true,
        Err(error) => error.kind() == std::io::ErrorKind::NotFound,
    }
}

async fn custom_request_endpoint(
    Json(CustomRequest {
        method,
        url,
        headers,
        body,
    }): Json<CustomRequest>,
) -> Response<String> {
    let headers2 = match vec_to_headermap(headers) {
        Ok(ok) => ok,
        Err(error) => {
            return response_with_headers(StatusCode::BAD_REQUEST, format!("Error 1: {error:?}"));
        }
    };

    let client = http_client();

    let request = match method.as_str() {
        "GET" => client.get(&url),
        "POST" => client.post(&url),
        "PUT" => client.put(&url),
        "PATCH" => client.patch(&url),
        "DELETE" => client.delete(&url),
        "HEAD" => client.head(&url),
        _ => {
            return response_with_headers(
                StatusCode::BAD_REQUEST,
                format!("Invalid method: {method}"),
            );
        }
    };

    let request2 = request.headers(headers2);

    let request3 = match body {
        Some(body2) => request2.body(body2),
        None => request2,
    };

    // The query is left out of the log in case it carries something secret.
    let url_without_query: &str = url.split('?').next().unwrap_or_default();
    let started = Instant::now();
    let sent = request3.send().await;
    let elapsed = started.elapsed();
    match &sent {
        Ok(response) if elapsed >= SLOW_REQUEST => println!(
            "Custom request {method} {url_without_query} answered {} after {elapsed:?}",
            response.status()
        ),
        Ok(_) => {}
        Err(error) => println!(
            "Custom request {method} {url_without_query} failed after {elapsed:?} (timed out: {}, couldn't connect: {})",
            error.is_timeout(),
            error.is_connect()
        ),
    }

    match sent {
        Ok(response) => {
            let status = response.status();
            let response_text = match response.text().await {
                Ok(text) => text,
                Err(error) => {
                    return response_with_headers(
                        StatusCode::BAD_REQUEST,
                        format!("Error 2: {error:?}"),
                    );
                }
            };

            response_with_headers(status, response_text)
        }
        Err(error) => {
            response_with_headers(StatusCode::BAD_REQUEST, format!("Error 3:  {error:?}"))
        }
    }
}

async fn push_notification_endpoint(
    Json(PushNotification {
        endpoint,
        p256dh,
        auth,
        private_key,
        title,
        body,
        encrypted_body,
        sent_by,
        icon,
        navigate,
        data,
        mutable,
        is_declarative,
    }): Json<PushNotification>,
) -> Response<String> {
    // You would likely get this by deserializing a browser `pushSubscription` object.
    let subscription_info: SubscriptionInfo = SubscriptionInfo::new(endpoint, p256dh, auth);

    let content: Notification<String> = Notification::new(
        title,
        navigate,
        Some(body),
        Some(icon),
        data,
        encrypted_body,
        sent_by,
    );

    let key = match web_push::VapidSignatureBuilder::from_base64(&private_key, &subscription_info) {
        Ok(key2) => key2,
        Err(_) => return response_with_headers(StatusCode::BAD_REQUEST, String::from("Error 1")),
    };

    let content = match content.to_payload(is_declarative, mutable) {
        Ok(content2) => content2,
        Err(_) => return response_with_headers(StatusCode::BAD_REQUEST, String::from("Error 2")),
    };

    let sig_builder = match key.build() {
        Ok(sig_builder2) => sig_builder2,
        Err(_) => return response_with_headers(StatusCode::BAD_REQUEST, String::from("Error 3")),
    };

    let mut builder: web_push::WebPushMessageBuilder<'_> =
        web_push::WebPushMessageBuilder::new(&subscription_info);

    builder.set_payload(web_push::ContentEncoding::Aes128Gcm, &content);
    builder.set_vapid_signature(sig_builder);

    let client = match web_push::IsahcWebPushClient::new() {
        Ok(client2) => client2,
        Err(_) => return response_with_headers(StatusCode::BAD_REQUEST, String::from("Error 4")),
    };

    let builder = match builder.build() {
        Ok(builder2) => builder2,
        Err(error) => {
            return response_with_headers(StatusCode::BAD_REQUEST, format!("Error 5: {error:?}"));
        }
    };

    match web_push::WebPushClient::send(&client, builder).await {
        Ok(()) => response_with_headers(StatusCode::OK, ""),
        Err(error) => response_with_headers(
            StatusCode::BAD_REQUEST,
            match error {
                web_push::WebPushError::Unspecified => String::from("Error 6"),
                web_push::WebPushError::Unauthorized(error_info) => format!(
                    "Error 7. Error: {:?} Message: {:?}",
                    &error_info.error, &error_info.message
                ),
                web_push::WebPushError::BadRequest(error_info) => format!(
                    "Bad request. Error: {:?} Message: {:?}",
                    &error_info.error, &error_info.message
                ),
                web_push::WebPushError::ServerError {
                    retry_after: _,
                    info: _,
                } => String::from("Error 8"),
                web_push::WebPushError::NotImplemented(error_info) => format!(
                    "Error 9. Error: {:?} Message: {:?}",
                    &error_info.error, &error_info.message
                ),
                web_push::WebPushError::InvalidUri => String::from("Error 10"),
                web_push::WebPushError::EndpointNotValid(error_info) => format!(
                    "Error 11. Error: {:?} Message: {:?}",
                    &error_info.error, &error_info.message
                ),
                web_push::WebPushError::EndpointNotFound(error_info) => format!(
                    "Error 12. Error: {:?} Message: {:?}",
                    &error_info.error, &error_info.message
                ),
                web_push::WebPushError::PayloadTooLarge => String::from("Error 13"),
                web_push::WebPushError::Io(_) => String::from("Error 14"),
                web_push::WebPushError::InvalidPackageName => String::from("Error 15"),
                web_push::WebPushError::InvalidTtl => String::from("Error 16"),
                web_push::WebPushError::InvalidTopic => String::from("Error 17"),
                web_push::WebPushError::MissingCryptoKeys => String::from("Error 18"),
                web_push::WebPushError::InvalidCryptoKeys => String::from("Error 19"),
                web_push::WebPushError::InvalidResponse => String::from("Error 20"),
                web_push::WebPushError::InvalidClaims => String::from("Error 21"),
                web_push::WebPushError::ResponseTooLarge => String::from("Error 22"),
                web_push::WebPushError::Other(other) => {
                    format!("Error 23: {:?}", &other.message)
                }
            },
        ),
    }
}

/// Who an upload is being done on behalf of.
enum Uploader {
    /// A browser. The session id came out of the `sid` cookie, which the browser
    /// attaches itself and page scripts cannot read in production, so unlike the
    /// session id hash it used to send it is not something a caller can choose.
    Session(String),
    /// Our own backend, which has no cookie to be identified by and proves who
    /// it is with the server secret instead.
    Backend,
}

/// Reads the `sid` cookie. Two kinds of value are refused rather than returned:
///
/// A value containing a comma, because the session id is passed to Lamdera as
/// one comma separated field among several, and a comma in it would let the
/// caller write the fields either side.
///
/// An empty value, because an empty session id is how `is_file_upload_allowed`
/// tells Lamdera the upload was the backend's own. A caller sending `sid=` would
/// otherwise be taken for the backend and allowed to upload without any session
/// at all.
pub fn session_id_from_cookie(headers: &HeaderMap) -> Option<String> {
    headers
        .get("cookie")?
        .to_str()
        .ok()?
        .split(';')
        .find_map(|pair| {
            let (name, value) = pair.split_once('=')?;
            let session_id: &str = value.trim();
            (name.trim() == "sid" && !session_id.is_empty() && !session_id.contains(','))
                .then(|| session_id.to_owned())
        })
}

fn uploader(state: &Mutex<AppState>, headers: &HeaderMap) -> Option<Uploader> {
    let is_backend: bool = match headers.get("x-secret-key").and_then(|v| v.to_str().ok()) {
        Some(provided) => provided
            .as_bytes()
            .to_vec()
            .ct_eq(&state.lock().unwrap().secret_key)
            .into(),
        None => false,
    };

    if is_backend {
        Some(Uploader::Backend)
    } else {
        session_id_from_cookie(headers).map(Uploader::Session)
    }
}

async fn upload_endpoint(
    State(state): State<Arc<Mutex<AppState>>>,
    request: Request,
) -> Response<String> {
    let uploader: Option<Uploader> = uploader(&state, request.headers());
    let secret_key: Vec<u8> = state.lock().unwrap().secret_key.clone();

    match (uploader, request.extract::<Bytes, _>().await) {
        (Some(uploader2), Ok(bytes)) => file_upload_helper(&secret_key, &uploader2, bytes).await,
        _ => response_with_headers(
            StatusCode::UNAUTHORIZED,
            String::from("Invalid permissions 1"),
        ),
    }
}

/// How big an encrypted thumbnail may be. The client makes these at most
/// `MAX_THUMBNAIL_HEIGHT * 3` by `MAX_THUMBNAIL_HEIGHT` and encodes them as webp,
/// which lands well under this. The limit is here to bound what a caller who
/// isn't our own client can write, since an encrypted thumbnail cannot be
/// decoded to check it is what it claims to be.
const MAX_ENCRYPTED_THUMBNAIL_BYTES: usize = 1024 * 1024;

/// Splits an encrypted upload into its thumbnail and its file.
///
/// The body is the thumbnail's length as a big endian `u32`, then that many bytes
/// of thumbnail, then the rest is the file. A length of zero means no thumbnail
/// was sent. Only the thumbnail needs a length: the file is whatever is left.
fn split_encrypted_upload(bytes: &Bytes) -> Option<(Bytes, Bytes)> {
    let length_bytes: [u8; 4] = bytes.get(0..4)?.try_into().ok()?;
    let thumbnail_length = usize::try_from(u32::from_be_bytes(length_bytes)).ok()?;
    let file_start: usize = 4usize.checked_add(thumbnail_length)?;

    if file_start > bytes.len() {
        return None;
    }

    Some((bytes.slice(4..file_start), bytes.slice(file_start..)))
}

/// An encrypted file, and optionally a thumbnail of it, in one request.
///
/// The server is handed ciphertext, so unlike `/file/upload` there is no metadata
/// it can read and no thumbnail it can make. The client makes the thumbnail
/// instead and sends it along here, where it is stored under the same hash as the
/// file so that nothing has to keep track of a second one.
async fn upload_encrypted_endpoint(
    State(state): State<Arc<Mutex<AppState>>>,
    request: Request,
) -> Response<String> {
    let uploader: Option<Uploader> = uploader(&state, request.headers());
    let secret_key: Vec<u8> = state.lock().unwrap().secret_key.clone();

    let (uploader2, bytes) = match (uploader, request.extract::<Bytes, _>().await) {
        (Some(uploader2), Ok(bytes)) => (uploader2, bytes),
        _ => {
            return response_with_headers(
                StatusCode::UNAUTHORIZED,
                String::from("Invalid permissions"),
            );
        }
    };

    let (thumbnail, file) = match split_encrypted_upload(&bytes) {
        Some(split) => split,
        None => {
            return response_with_headers(
                StatusCode::BAD_REQUEST,
                String::from("Expected a thumbnail length, a thumbnail, then a file"),
            );
        }
    };

    if thumbnail.len() > MAX_ENCRYPTED_THUMBNAIL_BYTES {
        return response_with_headers(
            StatusCode::PAYLOAD_TOO_LARGE,
            format!("A thumbnail can be at most {MAX_ENCRYPTED_THUMBNAIL_BYTES} bytes"),
        );
    }

    let hash = hash_bytes(&file);

    // The size the file is displayed at is in the message the file is attached
    // to, which is encrypted too, so there is nothing to report here.
    if is_file_upload_allowed(&secret_key, hash.clone(), file.len(), &uploader2, (0, 0))
        .await
        .is_err()
    {
        return response_with_headers(
            StatusCode::UNAUTHORIZED,
            String::from("Invalid permissions"),
        );
    }

    // Reached only once the caller is known to be allowed to upload, so that the
    // answer doesn't tell a stranger which files already have a thumbnail.
    store_encrypted_upload(&hash, &thumbnail, &file).await
}

/// Writes an encrypted upload, refusing a thumbnail for a file that has one.
///
/// A thumbnail is written once and never replaced: it is stored under the file's
/// own hash, so overwriting one would change what everyone sees of a file that is
/// already stored.
async fn store_encrypted_upload(hash: &str, thumbnail: &Bytes, file: &Bytes) -> Response<String> {
    let thumbnail_path = thumbnail_filepath(hash);

    if !thumbnail.is_empty()
        && tokio::fs::try_exists(&thumbnail_path)
            .await
            .unwrap_or(false)
    {
        return response_with_headers(
            StatusCode::CONFLICT,
            String::from("That file already has a thumbnail"),
        );
    }

    let path = filepath(hash);

    if !tokio::fs::try_exists(&path).await.unwrap_or(false)
        && tokio::fs::write(&path, file).await.is_err()
    {
        return response_with_headers(
            StatusCode::INTERNAL_SERVER_ERROR,
            String::from("Internal error"),
        );
    }

    if !thumbnail.is_empty() && tokio::fs::write(&thumbnail_path, thumbnail).await.is_err() {
        return response_with_headers(
            StatusCode::INTERNAL_SERVER_ERROR,
            String::from("Internal error"),
        );
    }

    json_response_with_headers(
        StatusCode::OK,
        serde_json::to_string(&UploadResponse {
            image_metadata: None,
            video_metadata: None,
            hash: String::from(hash),
        })
        .unwrap(),
    )
}

/// Lives under `/file/internal/` because only the backend fetches attachments by
/// url, so `require_internal_secret` has already checked the caller by the time
/// this runs.
async fn upload_url_endpoint(
    State(state): State<Arc<Mutex<AppState>>>,
    Json(UploadUrl { url, headers }): Json<UploadUrl>,
) -> Response<String> {
    let secret_key: Vec<u8> = state.lock().unwrap().secret_key.clone();

    let headers2 = match vec_to_headermap(headers) {
        Ok(ok) => ok,
        Err(error) => {
            return response_with_headers(StatusCode::BAD_REQUEST, format!("Error 1: {error:?}"));
        }
    };

    match get_keeping_headers(&url, headers2).await {
        Ok(response) if !response.status().is_success() => response_with_headers(
            StatusCode::BAD_GATEWAY,
            format!("Answered {}", response.status()),
        ),
        Ok(response) => match read_body_up_to(response, MAX_UPLOAD_BYTES).await {
            Ok(Some(bytes)) => file_upload_helper(&secret_key, &Uploader::Backend, bytes).await,
            Ok(None) => response_with_headers(
                StatusCode::PAYLOAD_TOO_LARGE,
                String::from("File too large"),
            ),
            Err(_) => response_with_headers(
                StatusCode::UNAUTHORIZED,
                String::from("Invalid permissions 2"),
            ),
        },
        Err(error) => response_with_headers(
            StatusCode::UNAUTHORIZED,
            format!("Invalid permissions 1: {error}"),
        ),
    }
}

const MAX_REDIRECTS: usize = 10;

/// files.slack.com answers with a redirect to files-origin.slack.com, and reqwest drops the
/// Cookie and Authorization headers whenever a redirect changes host. The origin then sees a
/// request without credentials and sends its sign-in page, which got stored as the file. Here
/// redirects are followed by hand instead, and the headers go along to any https host under the
/// same parent domain as the first one.
async fn get_keeping_headers(
    url: &str,
    headers: HeaderMap<http::HeaderValue>,
) -> Result<reqwest::Response, String> {
    static CLIENT: OnceLock<reqwest::Client> = OnceLock::new();
    let client: reqwest::Client = CLIENT
        .get_or_init(|| {
            reqwest::Client::builder()
                .connect_timeout(Duration::from_secs(10))
                .timeout(Duration::from_secs(30))
                .redirect(reqwest::redirect::Policy::none())
                .build()
                .unwrap_or_default()
        })
        .clone();

    let first_url: reqwest::Url = reqwest::Url::parse(url).map_err(|error| error.to_string())?;
    let mut current_url: reqwest::Url = first_url.clone();

    for _ in 0..=MAX_REDIRECTS {
        let request = if may_receive_headers(&first_url, &current_url) {
            client.get(current_url.clone()).headers(headers.clone())
        } else {
            client.get(current_url.clone())
        };

        let response: reqwest::Response =
            request.send().await.map_err(|error| error.to_string())?;

        if !response.status().is_redirection() {
            // Without access to a file, Slack redirects to the workspace's sign-in page with the
            // file's path in `redir`. That page is not the file, so it shouldn't be stored as one.
            return if current_url != first_url
                && current_url.query_pairs().any(|(key, _)| key == "redir")
            {
                Err(String::from("Redirected to a sign-in page"))
            } else {
                Ok(response)
            };
        }

        current_url = response
            .headers()
            .get(http::header::LOCATION)
            .and_then(|location| location.to_str().ok())
            .and_then(|location| current_url.join(location).ok())
            .ok_or_else(|| String::from("Redirect without a valid location"))?;
    }

    Err(String::from("Too many redirects"))
}

fn may_receive_headers(first_url: &reqwest::Url, url: &reqwest::Url) -> bool {
    match (first_url.host_str(), url.host_str()) {
        (Some(first_host), Some(host)) => {
            first_url.scheme() == url.scheme()
                && first_url.port() == url.port()
                && (host == first_host
                    || first_host.split_once('.').is_some_and(|(_, parent)| {
                        parent.contains('.') && host.ends_with(&format!(".{parent}"))
                    }))
        }
        _ => false,
    }
}

/// Stops reading as soon as the body goes over `limit` (giving `None`), rather than holding
/// however much the other server sends in memory.
async fn read_body_up_to(
    mut response: reqwest::Response,
    limit: usize,
) -> Result<Option<Bytes>, reqwest::Error> {
    if response
        .content_length()
        .is_some_and(|length| length > limit as u64)
    {
        return Ok(None);
    }

    let mut body: Vec<u8> = Vec::new();
    while let Some(chunk) = response.chunk().await? {
        if body.len() + chunk.len() > limit {
            return Ok(None);
        }
        body.extend_from_slice(&chunk);
    }
    Ok(Some(Bytes::from(body)))
}

/// Should match RichText.maxImageHeight
const MAX_THUMBNAIL_HEIGHT: u32 = 600;

/// Where Lamdera answers RPC calls, which differs between the local `lamdera
/// live` and the deployed app.
pub fn rpc_url(endpoint: &str) -> String {
    if cfg!(debug_assertions) {
        format!("http://localhost:8000/_r/{endpoint}")
    } else {
        format!("https://at-chat.app/_r/{endpoint}")
    }
}

/// Asks Lamdera whether this upload is allowed.
///
/// The server secret goes along with the question so that Lamdera can tell our
/// answer apart from anyone else's: `_r/is-file-upload-allowed` is a public url,
/// and without it a stranger could register files that were never uploaded.
async fn is_file_upload_allowed(
    secret_key: &[u8],
    hash: String,
    size: usize,
    uploader: &Uploader,
    (width, height): (u32, u32),
) -> Result<(), ()> {
    // An empty session is how the backend says the upload was its own. It has
    // already proved that with the secret key, which Lamdera checks as well.
    let session_id: &str = match uploader {
        Uploader::Session(session_id2) => session_id2,
        Uploader::Backend => "",
    };

    match http_client()
        .post(rpc_url("is-file-upload-allowed"))
        .header("Content-Type", "text/plain")
        .header("x-secret-key", String::from_utf8_lossy(secret_key).as_ref())
        .body(format!("{hash},{size},{session_id},{width},{height}"))
        .send()
        .await
    {
        Ok(response) => match response.text().await {
            Ok(text) => {
                if text == "valid" {
                    Ok(())
                } else {
                    Err(())
                }
            }
            Err(_) => Err(()),
        },
        Err(_) => Err(()),
    }
}

#[derive(Debug, Serialize)]
pub struct ImageMetadata {
    pub image_size: (u32, u32),
    pub orientation: Option<u8>,
    pub gps_location: Option<Location>,
    pub camera_owner: Option<String>,
    pub exposure_time: Option<ExposureTime>,
    pub f_number: Option<f32>,
    pub focal_length: Option<f32>,
    pub iso_speed_rating: Option<u16>,
    pub make: Option<String>,
    pub model: Option<String>,
    pub software: Option<String>,
    pub user_comment: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct ExposureTime {
    numerator: u32,
    denominator: u32,
}

#[derive(Debug, Serialize)]
pub struct UploadResponse {
    image_metadata: Option<ImageMetadata>,
    video_metadata: Option<video::VideoMetadata>,
    hash: String,
}

fn default_image_metadata(width: u32, height: u32) -> ImageMetadata {
    ImageMetadata {
        image_size: (width, height),
        orientation: None,
        gps_location: None,
        camera_owner: None,
        exposure_time: None,
        f_number: None,
        focal_length: None,
        iso_speed_rating: None,
        make: None,
        model: None,
        software: None,
        user_comment: None,
    }
}

#[derive(Debug, Serialize)]
pub struct Location {
    pub lat: f64,
    pub lon: f64,
}

fn to_degrees((degrees, minutes, seconds): (f64, f64, f64)) -> f64 {
    degrees + minutes / 60.0 + seconds / (60.0 * 60.0)
}

fn image_metadata(
    width: u32,
    height: u32,
    format: image::ImageFormat,
    bytes: Vec<u8>,
) -> ImageMetadata {
    match format {
        image::ImageFormat::Jpeg => {
            match gufo_jpeg::Jpeg::new(bytes) {
                Ok(jpeg) => {
                    match jpeg.exif_data().next() {
                        Some(raw_exif) => match gufo_exif::Exif::new(raw_exif.to_vec()) {
                            Ok(exif) => {
                                let orientation: Option<gufo_common::orientation::Orientation> =
                                    exif.orientation();

                                let image_size: (u32, u32) = match orientation {
                                    Some(orientation2) => match orientation2 {
                                        gufo_common::orientation::Orientation::Rotation90 | gufo_common::orientation::Orientation::Rotation270 | gufo_common::orientation::Orientation::MirroredRotation90 | gufo_common::orientation::Orientation::MirroredRotation270 => (height, width),
                                        gufo_common::orientation::Orientation::Id | gufo_common::orientation::Orientation::Rotation180 | gufo_common::orientation::Orientation::Mirrored | gufo_common::orientation::Orientation::MirroredRotation180 => (width, height),
                                    },
                                    None => (width, height),
                                };

                                ImageMetadata {
                                    image_size,
                                    orientation: orientation.map(|a| a as u8),
                                    gps_location: exif.gps_location().map(|a| Location {
                                        lat: to_degrees(a.lat.as_deg_min_sec()),
                                        lon: to_degrees(a.lon.as_deg_min_sec()),
                                    }),
                                    camera_owner: exif.camera_owner(),
                                    exposure_time: exif.exposure_time().map(|(a, b)| {
                                        ExposureTime {
                                            numerator: a,
                                            denominator: b,
                                        }
                                    }),
                                    f_number: exif.f_number(),
                                    focal_length: exif.focal_length(),
                                    iso_speed_rating: exif.iso_speed_rating(),
                                    make: exif.make(),
                                    model: exif.model(),
                                    software: exif.software(),
                                    user_comment: exif.user_comment(),
                                }
                            }
                            Err(_) => default_image_metadata(width, height),
                        },
                        None => default_image_metadata(width, height),
                    }
                }
                Err(_) => default_image_metadata(width, height),
            }
        }
        _ => default_image_metadata(width, height),
    }
}

/// What an upload is, as far as can be told without decoding it. Decoding waits until
/// Lamdera has said the upload is allowed, because a png of a few kilobytes can decode
/// into hundreds of megabytes, and the caller hasn't been checked for anything yet beyond
/// sending some `sid` cookie.
enum ProbedUpload {
    Image(ImageFormat, ImageMetadata),
    // Not something the image crate can read. It might still be a video, in
    // which case the container header has plenty to say about it.
    NotImage(Option<video::VideoMetadata>),
}

fn probe_upload(bytes: &Bytes) -> ProbedUpload {
    let reader = ImageReader::new(std::io::Cursor::new(bytes));

    match reader
        .with_guessed_format()
        .map(|a| (a.format(), a.into_dimensions()))
    {
        Ok((Some(format), Ok((width, height)))) => ProbedUpload::Image(
            format,
            image_metadata(width, height, format, bytes.to_vec()),
        ),
        _ => ProbedUpload::NotImage(video::video_metadata(bytes)),
    }
}

fn encode_thumbnail(
    bytes: &Bytes,
    format: ImageFormat,
    orientation: Orientation,
) -> Option<Vec<u8>> {
    let image = ImageReader::with_format(std::io::Cursor::new(bytes), format)
        .decode()
        .ok()?;

    let mut resized_image = image.resize(
        MAX_THUMBNAIL_HEIGHT * 3,
        MAX_THUMBNAIL_HEIGHT,
        image::imageops::FilterType::Triangle,
    );
    resized_image.apply_orientation(orientation);

    let mut thumbnail: Vec<u8> = Vec::new();
    resized_image
        .write_to(
            &mut std::io::Cursor::new(&mut thumbnail),
            image::ImageFormat::WebP,
        )
        .ok()?;
    Some(thumbnail)
}

// Hashing a large file and decoding and resizing a large image are slow enough to hold
// up a worker thread, and every other request with it, so those run on the blocking pool.
async fn file_upload_helper(
    secret_key: &[u8],
    uploader: &Uploader,
    bytes: Bytes,
) -> Response<String> {
    let size = bytes.len();

    let bytes2 = bytes.clone();
    let (hash, probed) =
        match tokio::task::spawn_blocking(move || (hash_bytes(&bytes2), probe_upload(&bytes2)))
            .await
        {
            Ok(ok) => ok,
            Err(_) => {
                return response_with_headers(
                    StatusCode::INTERNAL_SERVER_ERROR,
                    String::from("Internal error"),
                );
            }
        };

    let display_size: (u32, u32) = match &probed {
        ProbedUpload::Image(_, metadata) => metadata.image_size,
        ProbedUpload::NotImage(Some(metadata)) => metadata.video_size,
        ProbedUpload::NotImage(None) => (0, 0),
    };

    if is_file_upload_allowed(secret_key, hash.clone(), size, uploader, display_size)
        .await
        .is_err()
    {
        return response_with_headers(
            StatusCode::UNAUTHORIZED,
            String::from("Invalid permissions"),
        );
    }

    let path = filepath(&hash);

    if tokio::fs::try_exists(&path).await.unwrap_or(false) {
        return json_response_with_headers(StatusCode::OK, upload_response(probed, hash));
    }

    if tokio::fs::write(path, &bytes).await.is_err() {
        return response_with_headers(
            StatusCode::INTERNAL_SERVER_ERROR,
            String::from("Internal error"),
        );
    }

    if let ProbedUpload::Image(format, metadata) = &probed {
        let format2: ImageFormat = *format;
        let orientation: Orientation = match metadata.orientation {
            Some(orientation2) => {
                Orientation::from_exif(orientation2).unwrap_or(Orientation::NoTransforms)
            }
            None => Orientation::NoTransforms,
        };
        let (width, height) = metadata.image_size;

        if (height > MAX_THUMBNAIL_HEIGHT || width > MAX_THUMBNAIL_HEIGHT * 3)
            && let Ok(Some(thumbnail)) =
                tokio::task::spawn_blocking(move || encode_thumbnail(&bytes, format2, orientation))
                    .await
        {
            let _ = tokio::fs::write(thumbnail_filepath(&hash), thumbnail).await;
        }
    }

    json_response_with_headers(StatusCode::OK, upload_response(probed, hash))
}

fn upload_response(probed: ProbedUpload, hash: String) -> String {
    let (image_metadata, video_metadata) = match probed {
        ProbedUpload::Image(_, metadata) => (Some(metadata), None),
        ProbedUpload::NotImage(metadata) => (None, metadata),
    };

    serde_json::to_string(&UploadResponse {
        image_metadata,
        video_metadata,
        hash,
    })
    .unwrap()
}

/// The page these endpoints are called from, and the only origin they answer
/// for. It cannot be `*` any more: browsers reject a wildcard on a request that
/// carries credentials, and uploads now rely on the `sid` cookie being sent.
pub const fn allowed_origin() -> &'static str {
    if cfg!(debug_assertions) {
        // Lamdera live serves the app from a different port to this server,
        // which makes every request cross-origin during development.
        "http://localhost:8000"
    } else {
        "https://at-chat.app"
    }
}

fn response_with_headers(status_code: StatusCode, body: impl Into<String>) -> Response<String> {
    Response::builder()
        .status(status_code)
        .header("Access-Control-Allow-Origin", allowed_origin())
        .header("Access-Control-Allow-Credentials", "true")
        .header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        .header("Access-Control-Allow-Headers", "content-type, x-secret-key")
        .header("Content-Type", "text/plain")
        .body(body.into())
        .unwrap()
}

fn json_response_with_headers(
    status_code: StatusCode,
    body: impl Into<String>,
) -> Response<String> {
    Response::builder()
        .status(status_code)
        .header("Access-Control-Allow-Origin", allowed_origin())
        .header("Access-Control-Allow-Credentials", "true")
        .header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        .header("Access-Control-Allow-Headers", "content-type, x-secret-key")
        .header("Content-Type", "application/json")
        .body(body.into())
        .unwrap()
}

// A hash is also a filename, so anything that could step outside the storage
// directory has to be turned away.
fn is_valid_hash(hash: &str) -> bool {
    !hash.is_empty()
        && hash
            .chars()
            .all(|x| x.is_ascii_alphanumeric() || x == '-' || x == '_')
}

fn hash_bytes(bytes: &Bytes) -> String {
    base64_encode(&Sha224::digest(bytes))
}

// Storage is the s3fs mount of the bucket, so a read can fail because the bucket didn't
// answer rather than because the file is gone. Only the second is a 404; anything else
// is logged and answered with a 503 so a hiccup doesn't look like a lost file.
fn storage_read_failed(what: &str, hash: &str, error: std::io::Error) -> http::Response<Body> {
    if error.kind() == std::io::ErrorKind::NotFound {
        Response::builder()
            .status(StatusCode::NOT_FOUND)
            .body(Body::from("File not found"))
            .unwrap()
    } else {
        println!("Couldn't read {what} {hash} from storage: {error:?}");

        Response::builder()
            .status(StatusCode::SERVICE_UNAVAILABLE)
            .header("Retry-After", "10")
            .body(Body::from("Couldn't read the file, try again soon"))
            .unwrap()
    }
}

async fn get_file_thumbnail_endpoint(Path(hash): Path<String>) -> http::Response<Body> {
    if is_valid_hash(&hash) {
        match tokio::fs::read(thumbnail_filepath(&hash)).await {
            Result::Ok(data) => Response::builder()
                .status(StatusCode::OK)
                .header("Content-Type", "image/webp")
                .header("Content-Disposition", "inline")
                .header("Cache-Control", IMMUTABLE_CACHE_CONTROL)
                .body(Body::from(data))
                .unwrap(),
            Result::Err(error) => storage_read_failed("thumbnail", &hash, error),
        }
    } else {
        Response::builder()
            .status(StatusCode::BAD_REQUEST)
            .body(Body::from(format!("{hash} is an invalid filename")))
            .unwrap()
    }
}

async fn discord_sticker_endpoint(sticker_path: Path<String>) -> http::Response<Body> {
    let sticker_path2 = sticker_path.to_string();
    if sticker_path2
        .chars()
        .all(|x| x.is_ascii_alphanumeric() || x == '.')
        && sticker_path2.len() < 50
    {
        let bytes = match http_client()
            .get(format!("https://discord.com/stickers/{}", sticker_path2))
            .send()
            .await
        {
            Ok(response) => response.bytes().await,
            Err(error) => Err(error),
        };

        match bytes {
            Ok(bytes2) => Response::builder()
                .status(StatusCode::OK)
                .header("Cache-Control", IMMUTABLE_CACHE_CONTROL)
                .body(Body::from(bytes2))
                .unwrap(),
            Err(_) => Response::builder()
                .status(StatusCode::BAD_REQUEST)
                .body(Body::from(format!("Sticker does not exist")))
                .unwrap(),
        }
    } else {
        Response::builder()
            .status(StatusCode::BAD_REQUEST)
            .body(Body::from(format!("Invalid sticker format")))
            .unwrap()
    }
}

/// Favicons change rarely, so a week keeps the browser from asking for the same
/// icon on every page load. A site with no favicon gets a shorter expiry in case
/// it adds one.
const FAVICON_CACHE_CONTROL: &str = "public, max-age=604800";
const MISSING_FAVICON_CACHE_CONTROL: &str = "public, max-age=86400";

fn is_valid_favicon_host(host: &str) -> bool {
    !host.is_empty()
        && host.len() <= 253
        && host
            .chars()
            .all(|x| x.is_ascii_alphanumeric() || x == '.' || x == '-')
}

/// Fetching link preview favicons through here rather than from DuckDuckGo
/// directly means DuckDuckGo sees the server instead of each user's IP address.
async fn favicon_endpoint(Path(host): Path<String>) -> http::Response<Body> {
    if !is_valid_favicon_host(&host) {
        return Response::builder()
            .status(StatusCode::BAD_REQUEST)
            .body(Body::from("Invalid host"))
            .unwrap();
    }

    let response = match embed_client() {
        Some(client) => client
            .get(format!("https://icons.duckduckgo.com/ip2/{host}.ico"))
            .send()
            .await
            .ok(),
        None => None,
    };

    match response {
        Some(response2) => {
            let status = response2.status();
            let content_type = response2
                .headers()
                .get(reqwest::header::CONTENT_TYPE)
                .and_then(|v| v.to_str().ok())
                .filter(|v| v.starts_with("image/"))
                .map(|v| v.to_owned());

            // DuckDuckGo answers a site without a favicon with a 404 carrying a
            // placeholder image, so that is passed on as it is.
            match (content_type, response2.bytes().await) {
                (Some(content_type2), Ok(bytes))
                    if status.is_success() || status == StatusCode::NOT_FOUND =>
                {
                    Response::builder()
                        .status(status)
                        .header("Content-Type", content_type2)
                        .header(
                            "Cache-Control",
                            if status.is_success() {
                                FAVICON_CACHE_CONTROL
                            } else {
                                MISSING_FAVICON_CACHE_CONTROL
                            },
                        )
                        .header("Content-Security-Policy", SANDBOX_CSP)
                        .header("X-Content-Type-Options", NOSNIFF)
                        .body(Body::from(bytes))
                        .unwrap()
                }
                _ => Response::builder()
                    .status(StatusCode::BAD_GATEWAY)
                    .body(Body::from("Failed to load favicon"))
                    .unwrap(),
            }
        }
        None => Response::builder()
            .status(StatusCode::BAD_GATEWAY)
            .body(Body::from("Failed to load favicon"))
            .unwrap(),
    }
}

/// Files are addressed by a hash of their contents, so the bytes behind a given
/// URL can never change and the browser is free to keep them indefinitely
/// without revalidating. Without this the browser has no expiry and no
/// validator to work with, so every avatar and guild icon is redownloaded on
/// each page load.
const IMMUTABLE_CACHE_CONTROL: &str = "public, max-age=31536000, immutable";

/// Uploads are served from the same origin as the app, so an html or svg file
/// among them would otherwise run script with everything at-chat.app has:
/// the `sid` cookie, local storage, and the app's own requests. `sandbox` drops
/// the response into an opaque origin with no allowances, so such a file can no
/// longer read any of that, run script, submit a form or navigate the tab.
///
/// Images, video and audio are unaffected. The directive only applies to a
/// response loaded as a document, which is what a click on a file link does; an
/// `<img>` or `<video>` in the chat ignores it.
///
/// Pdfs need an allowance and get their own value below. Whatever is added here,
/// never pair `allow-scripts` with `allow-same-origin`: either alone keeps the
/// origin opaque, but together they undo it and hand the file back the access
/// this is taking away.
const SANDBOX_CSP: &str = "sandbox";

/// Safari draws a pdf with a viewer that is itself an html document driven by
/// script, so a bare `sandbox` leaves it unable to show the file at all.
/// `allow-scripts` gives that viewer its script back without giving up what the
/// sandbox is for: the origin stays opaque while `allow-same-origin` is absent,
/// so script here still cannot reach the sid cookie or the app's storage.
const PDF_SANDBOX_CSP: &str = "sandbox allow-scripts";

/// Which of the two a file is served with.
///
/// The content type is whatever the url asked for rather than anything about the
/// stored file, so any upload can claim to be a pdf and be served with script
/// allowed. That costs nothing while the origin is opaque, and `nosniff` is what
/// stops those bytes being rendered as the html they might really be.
///
/// Matching the type by name rather than by its index in `CONTENT_TYPES` keeps
/// this pointing at pdfs when entries are added to that list.
fn sandbox_csp(content_type: &str) -> &'static str {
    if content_type == "application/pdf" {
        PDF_SANDBOX_CSP
    } else {
        SANDBOX_CSP
    }
}

/// The content type on these responses is the one the url asked for, and the
/// sandbox above is chosen from it. Letting the browser sniff a different type
/// out of the bytes would decide the file is something other than what that
/// choice was made for.
const NOSNIFF: &str = "nosniff";

/// Read from disk as it's sent, since a call recording's zip can be gigabytes long.
async fn get_file_endpoint(
    Path((content_type_index, hash)): Path<(String, String)>,
    headers: HeaderMap,
) -> http::Response<Body> {
    if is_valid_hash(&hash) {
        let mut opened = match tokio::fs::File::open(filepath(&hash)).await {
            Ok(opened) => opened,
            Err(error) => return storage_read_failed("file", &hash, error),
        };
        let size: u64 = match opened.metadata().await {
            Ok(metadata) => metadata.len(),
            Err(error) => return storage_read_failed("file", &hash, error),
        };
        let content_type = match content_type_index.parse::<usize>() {
            Ok(index) => content_types::CONTENT_TYPES.get(index),
            Err(_) => None,
        };
        // A file's name is its hash, so the hash is all a browser needs to know that the
        // part it already has is of the same file.
        let etag: String = format!("\"{hash}\"");

        let (status, start, length) = match requested_range(&headers, &etag, size) {
            RequestedRange::Whole => (StatusCode::OK, 0, size),
            RequestedRange::Part { start, end } => {
                (StatusCode::PARTIAL_CONTENT, start, end - start + 1)
            }
            RequestedRange::Unsatisfiable => {
                return Response::builder()
                    .status(StatusCode::RANGE_NOT_SATISFIABLE)
                    .header("Accept-Ranges", "bytes")
                    .header("ETag", &etag)
                    .header("Content-Range", format!("bytes */{size}"))
                    .body(Body::empty())
                    .unwrap();
            }
        };
        if tokio::io::AsyncSeekExt::seek(&mut opened, std::io::SeekFrom::Start(start))
            .await
            .is_err()
        {
            return Response::builder()
                .status(StatusCode::INTERNAL_SERVER_ERROR)
                .body(Body::from("Couldn't read the file"))
                .unwrap();
        }
        let mut builder = Response::builder()
            .status(status)
            .header("Accept-Ranges", "bytes")
            .header("ETag", &etag)
            .header("Content-Length", length.to_string());
        if status == StatusCode::PARTIAL_CONTENT {
            builder = builder.header(
                "Content-Range",
                format!("bytes {start}-{}/{size}", start + length - 1),
            );
        }
        let sending = Sending {
            path: format!("/file/{content_type_index}/{hash}"),
            size,
            end: start + length,
            sent: start,
            started: Instant::now(),
            finished: false,
        };
        let body = reader_body(tokio::io::AsyncReadExt::take(opened, length), sending);
        match content_type {
            Some(content_type2) => builder
                .header("Content-Type", *content_type2)
                .header("Content-Disposition", "inline")
                .header("Cache-Control", IMMUTABLE_CACHE_CONTROL)
                .header("Content-Security-Policy", sandbox_csp(content_type2))
                .header("X-Content-Type-Options", NOSNIFF)
                .body(body)
                .unwrap(),
            // No content type to send, so the browser would otherwise
            // sniff one out of the bytes and could land on html. This
            // branch is only reached by a url with an index the app never
            // generates, so refusing to guess costs nothing.
            None => builder
                .header("Cache-Control", IMMUTABLE_CACHE_CONTROL)
                .header("Content-Security-Policy", SANDBOX_CSP)
                .header("X-Content-Type-Options", NOSNIFF)
                .body(body)
                .unwrap(),
        }
    } else {
        Response::builder()
            .status(StatusCode::BAD_REQUEST)
            .body(Body::from(format!("{hash} is an invalid filename")))
            .unwrap()
    }
}

enum RequestedRange {
    Whole,
    Part { start: u64, end: u64 },
    Unsatisfiable,
}

// Only a single range is answered, which is what a browser resuming a download asks for.
// Anything else gets the whole file, as does a resume of some other file (If-Range).
fn requested_range(headers: &HeaderMap, etag: &str, size: u64) -> RequestedRange {
    if let Some(if_range) = headers.get("If-Range")
        && if_range.to_str().ok() != Some(etag)
    {
        return RequestedRange::Whole;
    }
    let Some(range) = headers.get("Range").and_then(|value| value.to_str().ok()) else {
        return RequestedRange::Whole;
    };
    let Some((start_text, end_text)) = range
        .strip_prefix("bytes=")
        .and_then(|bytes| bytes.split_once('-'))
    else {
        return RequestedRange::Whole;
    };
    if start_text.is_empty() {
        // The last n bytes.
        return match end_text.trim().parse::<u64>() {
            Ok(0) | Err(_) => RequestedRange::Whole,
            Ok(_) if size == 0 => RequestedRange::Unsatisfiable,
            Ok(suffix) => RequestedRange::Part {
                start: size.saturating_sub(suffix),
                end: size - 1,
            },
        };
    }
    let Ok(start) = start_text.trim().parse::<u64>() else {
        return RequestedRange::Whole;
    };
    if start >= size {
        return RequestedRange::Unsatisfiable;
    }
    let end: u64 = if end_text.trim().is_empty() {
        size - 1
    } else {
        match end_text.trim().parse::<u64>() {
            Ok(end) if end >= start => end.min(size - 1),
            _ => return RequestedRange::Whole,
        }
    };
    RequestedRange::Part { start, end }
}

async fn fallback(uri: Uri) -> (StatusCode, String) {
    (StatusCode::NOT_FOUND, format!("No route for {uri}"))
}

/// Generated with Claude 4 Sonnet. Intentionally doesn't include padding = characters. Is url and filename safe.
fn base64_encode(data: &[u8]) -> String {
    const CHARS: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

    let mut result = String::new();
    let mut i: usize = 0;

    while i + 2 < data.len() {
        let b1 = data[i] as u32;
        let b2 = data[i + 1] as u32;
        let b3 = data[i + 2] as u32;

        let combined = (b1 << 16) | (b2 << 8) | b3;

        result.push(CHARS[((combined >> 18) & 0x3f) as usize] as char);
        result.push(CHARS[((combined >> 12) & 0x3f) as usize] as char);
        result.push(CHARS[((combined >> 6) & 0x3f) as usize] as char);
        result.push(CHARS[(combined & 0x3f) as usize] as char);

        i += 3;
    }

    match data.len() - i {
        1 => {
            let b1 = data[i] as u32;
            let combined = b1 << 16;
            result.push(CHARS[((combined >> 18) & 0x3f) as usize] as char);
            result.push(CHARS[((combined >> 12) & 0x3f) as usize] as char);
            // result.push('=');
            // result.push('=');
        }
        2 => {
            let b1 = data[i] as u32;
            let b2 = data[i + 1] as u32;
            let combined = (b1 << 16) | (b2 << 8);
            result.push(CHARS[((combined >> 18) & 0x3f) as usize] as char);
            result.push(CHARS[((combined >> 12) & 0x3f) as usize] as char);
            result.push(CHARS[((combined >> 6) & 0x3f) as usize] as char);
            // result.push('=');
        }
        _ => {} // No remaining bytes
    }

    result
}

/// Declarative notification that can be used to populate the payload of a web push.
///
/// See <https://webkit.org/blog/16535/meet-declarative-web-push>
#[derive(Debug, Serialize)]
pub struct Notification<D> {
    pub title: String,
    pub navigate: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub body: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub lang: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub dir: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub tag: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub image: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub icon: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub badge: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub vibrate: Option<Vec<u32>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub timestamp: Option<u64>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub renotify: Option<bool>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub silent: Option<bool>,

    #[serde(skip_serializing_if = "Option::is_none", rename = "requireInteraction")]
    pub require_interaction: Option<bool>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub data: Option<D>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub actions: Option<Vec<NotificationAction>>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub encrypted_body: Option<String>,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub sent_by: Option<f64>,
}

#[derive(Debug, Serialize)]
pub struct NotificationAction {
    pub title: String,
    pub action: String,
    pub navigate: String,

    #[serde(skip_serializing_if = "Option::is_none")]
    pub icon: Option<String>,
}

impl<D: Serialize> Notification<D> {
    pub fn new(
        title: String,
        navigate: String,
        body: Option<String>,
        icon: Option<String>,
        data: Option<D>,
        encrypted_body: Option<String>,
        sent_by: Option<f64>,
    ) -> Self {
        Self {
            title,
            navigate,
            lang: None,
            dir: None,
            tag: None,
            body,
            icon,
            image: None,
            badge: None,
            vibrate: None,
            timestamp: None,
            renotify: None,
            silent: None,
            require_interaction: None,
            data,
            actions: None,
            encrypted_body,
            sent_by,
        }
    }

    pub fn to_payload(&self, is_declarative: bool, mutable: bool) -> serde_json::Result<Vec<u8>> {
        serde_json::to_vec(&DeclarativePushPayload::new(self, is_declarative, mutable))
    }
}

#[derive(Debug, Serialize)]
struct DeclarativePushPayload<'a, D> {
    web_push: u16,
    pub notification: &'a Notification<D>,
    pub mutable: bool,
}

impl<'a, D: Serialize> DeclarativePushPayload<'a, D> {
    pub fn new(notification: &'a Notification<D>, is_declarative: bool, mutable: bool) -> Self {
        DeclarativePushPayload {
            web_push: if is_declarative { 8030 } else { 0 },
            notification,
            mutable: mutable,
        }
    }
}

#[derive(Debug, Serialize, Deserialize)]
pub struct PushNotification {
    pub endpoint: String,
    pub p256dh: String,
    pub auth: String,
    pub private_key: String,
    pub title: String,
    pub body: String,
    pub encrypted_body: Option<String>,
    pub sent_by: Option<f64>,
    pub icon: String,
    pub navigate: String,
    pub data: Option<String>,
    pub mutable: bool,
    pub is_declarative: bool,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct EmbedRequest {
    pub url: String,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct EmbedResponse {
    pub title: Option<String>,
    pub description: Option<String>,
    pub image: Option<ImageData>,
    /// Milliseconds since the unix epoch, which is the unit Embed.elm decodes.
    pub created_at: Option<i64>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct ImageData {
    pub url: String,
    pub width: u32,
    pub height: u32,
    pub format: Option<String>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct CustomRequest {
    pub method: String,
    pub url: String,
    pub headers: Vec<Header>,
    pub body: Option<String>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct Header {
    key: String,
    value: String,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct UploadUrl {
    pub url: String,
    /// Slack's files can only be downloaded with the user's credentials.
    #[serde(default)]
    pub headers: Vec<Header>,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn recording_paths_stay_inside_the_recordings_directory() {
        assert!(is_valid_recording_id("guild-0-3-1792977120973"));
        assert!(is_valid_recording_id("dm-1-2-1792977120973"));
        assert!(!is_valid_recording_id("../secret"));
        assert!(!is_valid_recording_id("guild/0"));
        assert!(!is_valid_recording_id(""));

        assert!(is_valid_recording_file_name(
            "VIDEO_Martin_2026-10-25_20-31-07.250.mp4"
        ));
        assert!(is_valid_recording_file_name(
            "AUDIO_Zoë_2026-10-25_20-31-07.250.wav"
        ));
        assert!(!is_valid_recording_file_name("VIDEO_../../secret.mp4"));
        assert!(!is_valid_recording_file_name("VIDEO_a\\b.mp4"));
        assert!(!is_valid_recording_file_name("secret.txt"));
        assert!(!is_valid_recording_file_name("VIDEO_a.txt"));
    }

    #[test]
    fn only_a_missing_file_is_a_404() {
        let missing = storage_read_failed(
            "file",
            "someHash",
            std::io::Error::from(std::io::ErrorKind::NotFound),
        );
        assert_eq!(missing.status(), StatusCode::NOT_FOUND);

        let bucket_hiccup = storage_read_failed(
            "file",
            "someHash",
            std::io::Error::from(std::io::ErrorKind::TimedOut),
        );
        assert_eq!(bucket_hiccup.status(), StatusCode::SERVICE_UNAVAILABLE);
    }

    #[test]
    fn slack_credentials_follow_redirects_to_other_slack_hosts_only() {
        let first = reqwest::Url::parse("https://files.slack.com/files-pri/T1-F1/a.png").unwrap();
        let may = |url: &str| may_receive_headers(&first, &reqwest::Url::parse(url).unwrap());

        assert!(may("https://files.slack.com/files-pri/T1-F1/a.png"));
        assert!(may("https://files-origin.slack.com/files-pri/T1-F1/a.png"));
        assert!(may(
            "https://team.slack.com/?redir=%2Ffiles-pri%2FT1-F1%2Fa.png"
        ));
        assert!(!may("http://files-origin.slack.com/files-pri/T1-F1/a.png"));
        assert!(!may(
            "https://files-origin.slack.com:8443/files-pri/T1-F1/a.png"
        ));
        assert!(!may("https://evilslack.com/"));
        assert!(!may("https://slack.com.evil.com/"));
        assert!(!may("https://example.com/"));

        let two_labels = reqwest::Url::parse("https://example.com/a.png").unwrap();
        assert!(!may_receive_headers(
            &two_labels,
            &reqwest::Url::parse("https://other.com/").unwrap()
        ));
    }

    #[tokio::test]
    async fn get_keeping_headers_sends_the_headers_after_a_redirect() {
        use axum::response::IntoResponse;

        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let router = axum::Router::new()
            .route(
                "/start",
                get(async || {
                    (StatusCode::FOUND, [(http::header::LOCATION, "/file")]).into_response()
                }),
            )
            .route(
                "/file",
                get(async |headers: HeaderMap| {
                    if headers
                        .get("cookie")
                        .is_some_and(|cookie| cookie == "d=the-cookie")
                    {
                        (StatusCode::OK, "the file").into_response()
                    } else {
                        (
                            StatusCode::FOUND,
                            [(http::header::LOCATION, "/?redir=%2Ffile")],
                        )
                            .into_response()
                    }
                }),
            )
            .route("/", get(async || "sign in page"));
        tokio::spawn(async move {
            let _ = axum::serve(listener, router).await;
        });

        let headers = vec_to_headermap(vec![Header {
            key: String::from("Cookie"),
            value: String::from("d=the-cookie"),
        }])
        .unwrap();
        let response = get_keeping_headers(&format!("http://{address}/start"), headers)
            .await
            .unwrap();

        assert_eq!(response.text().await.unwrap(), "the file");

        let no_headers = vec_to_headermap(vec![]).unwrap();
        assert!(
            get_keeping_headers(&format!("http://{address}/start"), no_headers)
                .await
                .is_err()
        );
    }

    // The host goes straight into the DuckDuckGo url, so anything that could
    // change its path or point it somewhere else has to be turned away.
    #[test]
    fn favicon_host_rejects_anything_but_a_hostname() {
        assert!(is_valid_favicon_host("github.com"));
        assert!(is_valid_favicon_host("my-site.co.uk"));
        assert!(!is_valid_favicon_host(""));
        assert!(!is_valid_favicon_host("evil.com/../other"));
        assert!(!is_valid_favicon_host("evil.com?x=1"));
        assert!(!is_valid_favicon_host("evil.com#x"));
        assert!(!is_valid_favicon_host("user@evil.com"));
        assert!(!is_valid_favicon_host(&"a".repeat(254)));
    }

    #[tokio::test]
    async fn favicon_endpoint_refuses_an_invalid_host() {
        let response = favicon_endpoint(Path("a/b".to_owned())).await;
        assert_eq!(response.status(), StatusCode::BAD_REQUEST);
    }

    // Regression test for the production crash where pasting a link to a binary
    // image file made post_embed feed the raw image bytes to the HTML parser,
    // overflowing the stack and aborting the whole server. The endpoint must now
    // return a response instead of crashing. If the host happens to be
    // unreachable from the test environment the endpoint still returns gracefully,
    // so this can never produce a false failure.
    #[tokio::test]
    async fn post_embed_does_not_crash_on_image_url() {
        let url = "https://at-chat.app/file/1/3SFn-guIRPHsr-z_L9bsJA9CCnWnDzWSKETXPA".to_owned();
        let response = post_embed(Json(EmbedRequest { url })).await;
        assert_eq!(
            response.status(),
            StatusCode::OK,
            "post_embed should return a response instead of crashing on an image URL"
        );
    }

    // Deterministic (offline) version of the same failure mode: a deeply nested
    // document recurses far enough in the parser to overflow a normal thread
    // stack. The dedicated large-stack parsing thread must absorb this without
    // aborting the process.
    #[tokio::test]
    async fn parse_html_safe_survives_deeply_nested_html() {
        let deep = "<div>".repeat(20_000);
        let result = parse_html_safe(deep, "https://example.com".to_owned()).await;
        assert!(
            result.is_some(),
            "deeply nested HTML should parse without crashing the server"
        );
    }

    // ---- helpers for hermetic metadata tests ----

    // Encode a solid-colour PNG of the given size, for serving as test image data.
    fn make_png(width: u32, height: u32) -> Vec<u8> {
        let buffer =
            image::ImageBuffer::from_pixel(width, height, image::Rgba([200u8, 100, 50, 255]));
        let mut bytes: Vec<u8> = Vec::new();
        image::DynamicImage::ImageRgba8(buffer)
            .write_to(&mut std::io::Cursor::new(&mut bytes), ImageFormat::Png)
            .expect("failed to encode test png");
        bytes
    }

    // Spawn a throwaway HTTP server on a random local port. `make_routes` receives
    // the server's own base URL (handy for embedding absolute links in HTML) and
    // returns the (path, content-type, body) responses to serve. Returns the base
    // URL the server is listening on.
    async fn spawn_test_server<F>(make_routes: F) -> String
    where
        F: FnOnce(&str) -> Vec<(&'static str, &'static str, Vec<u8>)>,
    {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
            .await
            .expect("failed to bind test server");
        let base = format!("http://{}", listener.local_addr().unwrap());

        let mut router = axum::Router::new();
        for (path, content_type, body) in make_routes(&base) {
            router = router.route(
                path,
                axum::routing::get(move || {
                    let body = body.clone();
                    async move { ([(axum::http::header::CONTENT_TYPE, content_type)], body) }
                }),
            );
        }

        tokio::spawn(async move {
            let _ = axum::serve(listener, router).await;
        });

        base
    }

    #[tokio::test]
    async fn read_body_up_to_stops_past_the_limit() {
        let base =
            spawn_test_server(|_base| vec![("/file", "application/octet-stream", vec![0; 10])])
                .await;
        let client = reqwest::Client::new();

        let response = client.get(format!("{base}/file")).send().await.unwrap();
        assert_eq!(read_body_up_to(response, 9).await.unwrap(), None);

        let response = client.get(format!("{base}/file")).send().await.unwrap();
        assert_eq!(
            read_body_up_to(response, 10).await.unwrap(),
            Some(Bytes::from(vec![0; 10]))
        );
    }

    #[tokio::test]
    async fn extracts_opengraph_metadata_from_html() {
        let base = spawn_test_server(|_base| {
            let html = r#"<html><head>
                <meta property="og:title" content="Hello World">
                <meta property="og:description" content="A short summary">
                <meta property="article:published_time" content="2020-01-02T03:04:05Z">
                </head><body>hi</body></html>"#
                .as_bytes()
                .to_vec();
            vec![("/", "text/html; charset=utf-8", html)]
        })
        .await;

        let client = reqwest::Client::new();
        let embed = build_embed(&client, &format!("{base}/"))
            .await
            .expect("expected an embed response");

        assert_eq!(
            embed.title.as_deref(),
            Some("Hello World"),
            "og:title should be extracted"
        );
        assert_eq!(
            embed.description.as_deref(),
            Some("A short summary"),
            "og:description should be extracted"
        );
        assert_eq!(
            embed.created_at,
            Some(1_577_934_245_000),
            "article:published_time should be parsed to a unix timestamp in milliseconds"
        );
        assert!(
            embed.image.is_none(),
            "no og:image was provided, so there should be no image"
        );
    }

    #[tokio::test]
    async fn direct_image_url_returns_image_dimensions() {
        let png = make_png(7, 4);
        let base = spawn_test_server(move |_base| vec![("/pic.png", "image/png", png)]).await;

        let client = reqwest::Client::new();
        let embed = build_embed(&client, &format!("{base}/pic.png"))
            .await
            .expect("expected an embed response");

        let image = embed.image.expect("expected image metadata");
        assert_eq!(
            (image.width, image.height),
            (7, 4),
            "image dimensions should be read from the file"
        );
        assert_eq!(image.format.as_deref(), Some("Png"), "format should be Png");
        // A link straight to an image is not an HTML page, so there is no
        // title/description to extract.
        assert!(
            embed.title.is_none(),
            "a direct image link has no page title"
        );
        assert!(
            embed.description.is_none(),
            "a direct image link has no page description"
        );
    }

    #[tokio::test]
    async fn resolves_image_from_og_image_tag() {
        let png = make_png(3, 9);
        let base = spawn_test_server(move |base| {
            let html = format!(
                r#"<html><head>
                    <meta property="og:title" content="Has Image">
                    <meta property="og:image" content="{base}/og.png">
                    </head><body></body></html>"#
            )
            .into_bytes();
            vec![
                ("/", "text/html; charset=utf-8", html),
                ("/og.png", "image/png", png),
            ]
        })
        .await;

        let client = reqwest::Client::new();
        let embed = build_embed(&client, &format!("{base}/"))
            .await
            .expect("expected an embed response");

        assert_eq!(
            embed.title.as_deref(),
            Some("Has Image"),
            "og:title should be extracted"
        );
        let image = embed.image.expect("expected og:image to be resolved");
        assert_eq!(
            (image.width, image.height),
            (3, 9),
            "og:image dimensions should be read from the linked file"
        );
        assert_eq!(image.format.as_deref(), Some("Png"), "format should be Png");
    }

    #[tokio::test]
    async fn page_without_metadata_returns_empty_fields() {
        let base = spawn_test_server(|_base| {
            vec![(
                "/",
                "text/html; charset=utf-8",
                b"<html><head><title>Plain</title></head><body>nothing here</body></html>".to_vec(),
            )]
        })
        .await;

        let client = reqwest::Client::new();
        let embed = build_embed(&client, &format!("{base}/"))
            .await
            .expect("expected an embed response");

        assert!(embed.title.is_none(), "no og:title -> no title");
        assert!(
            embed.description.is_none(),
            "no og:description -> no description"
        );
        assert!(embed.image.is_none(), "no og:image -> no image");
        assert!(
            embed.created_at.is_none(),
            "no article:published_time -> no created_at"
        );
    }

    // A tweet without media leaves og:image empty rather than leaving it out, and
    // an empty image url would otherwise be fetched and come back as nothing.
    #[tokio::test]
    async fn falls_back_to_twitter_image_when_og_image_is_empty() {
        let png = make_png(5, 2);
        let base = spawn_test_server(move |base| {
            let html = format!(
                r#"<html><head>
                    <meta property="og:image" content="">
                    <meta name="twitter:title" content="Only Twitter Tags">
                    <meta name="twitter:description" content="A summary">
                    <meta name="twitter:image" content="{base}/twitter.png">
                    </head><body></body></html>"#
            )
            .into_bytes();
            vec![
                ("/", "text/html; charset=utf-8", html),
                ("/twitter.png", "image/png", png),
            ]
        })
        .await;

        let client = reqwest::Client::new();
        let embed = build_embed(&client, &format!("{base}/"))
            .await
            .expect("expected an embed response");

        assert_eq!(
            embed.title.as_deref(),
            Some("Only Twitter Tags"),
            "twitter:title should stand in for a missing og:title"
        );
        assert_eq!(
            embed.description.as_deref(),
            Some("A summary"),
            "twitter:description should stand in for a missing og:description"
        );
        let image = embed.image.expect("expected twitter:image to be resolved");
        assert_eq!(
            (image.width, image.height),
            (5, 2),
            "the image should come from twitter:image"
        );
    }

    #[tokio::test]
    async fn error_pages_produce_no_embed() {
        let base = spawn_test_server(|_base| {
            vec![("/", "text/html; charset=utf-8", b"<html></html>".to_vec())]
        })
        .await;

        let client = reqwest::Client::new();
        assert!(
            build_embed(&client, &format!("{base}/nothing-here"))
                .await
                .is_none(),
            "a 404 should not be read as page content"
        );
    }

    // --- picking the site specific path out of a url ---

    #[test]
    fn finds_the_video_id_in_every_youtube_link_shape() {
        for (url, expected) in [
            ("https://www.youtube.com/watch?v=zjPRAM0WDgw", "zjPRAM0WDgw"),
            (
                "https://youtube.com/watch?v=zjPRAM0WDgw&t=90s",
                "zjPRAM0WDgw",
            ),
            (
                "https://m.youtube.com/watch?app=desktop&v=zjPRAM0WDgw",
                "zjPRAM0WDgw",
            ),
            (
                "https://music.youtube.com/watch?v=zjPRAM0WDgw",
                "zjPRAM0WDgw",
            ),
            (
                "https://youtu.be/XPHrx7HnEnU?is=WHUdottGe4ZEeXkb",
                "XPHrx7HnEnU",
            ),
            ("https://www.youtube.com/shorts/XPHrx7HnEnU", "XPHrx7HnEnU"),
            (
                "https://www.youtube.com/live/XPHrx7HnEnU?feature=share",
                "XPHrx7HnEnU",
            ),
            ("https://www.youtube.com/embed/XPHrx7HnEnU", "XPHrx7HnEnU"),
        ] {
            assert_eq!(
                youtube_video_id(url).as_deref(),
                Some(expected),
                "{url} should resolve to a video id"
            );
        }
    }

    #[test]
    fn leaves_links_that_name_no_youtube_video_alone() {
        for url in [
            "https://www.youtube.com/watch?list=PL123",
            "https://www.youtube.com/@LindsayEllisVids",
            "https://www.youtube.com/results?search_query=crab+rave",
            "https://youtu.be/",
            "https://notyoutube.com/watch?v=zjPRAM0WDgw",
            "https://klipy.com/gifs/crab-rave-11",
        ] {
            assert_eq!(
                youtube_video_id(url),
                None,
                "{url} names no video, so it should fall through to the generic path"
            );
        }
    }

    #[test]
    fn finds_the_status_path_in_a_vx_twitter_link() {
        for (url, expected) in [
            (
                "https://fixvx.com/coltyn_x/status/2101599413332500500?s=46&t=V_pjU4n",
                "coltyn_x/status/2101599413332500500",
            ),
            (
                "https://vxtwitter.com/Coltyn_x/status/2101599413332500500",
                "Coltyn_x/status/2101599413332500500",
            ),
            (
                "https://www.fixupx.com/Coltyn_x/status/2101599413332500500/photo/1",
                "Coltyn_x/status/2101599413332500500",
            ),
        ] {
            assert_eq!(
                vx_twitter_status_path(url).as_deref(),
                Some(expected),
                "{url} should resolve to a status path"
            );
        }
    }

    // x.com links are deliberately not rerouted through someone else's server.
    #[test]
    fn leaves_links_that_are_not_a_vx_twitter_status_alone() {
        for url in [
            "https://x.com/Coltyn_x/status/2101599413332500500",
            "https://twitter.com/Coltyn_x/status/2101599413332500500",
            "https://fixvx.com/Coltyn_x",
            "https://fixvx.com/Coltyn_x/status/not-a-number",
        ] {
            assert_eq!(
                vx_twitter_status_path(url),
                None,
                "{url} should fall through to the generic path"
            );
        }
    }

    // The two APIs are read by field name, and nothing else would notice if one of
    // them were spelled wrong.
    #[test]
    fn reads_the_fields_youtube_oembed_answers_with() {
        let oembed: YoutubeOembed = serde_json::from_str(
            r#"{"title":"I Tested Every Cruise Line to Find the Least Evil",
                "author_name":"Lindsay Ellis",
                "type":"video",
                "thumbnail_url":"https://i.ytimg.com/vi/zjPRAM0WDgw/hqdefault.jpg"}"#,
        )
        .expect("the sample oEmbed response should parse");

        assert_eq!(
            oembed.title.as_deref(),
            Some("I Tested Every Cruise Line to Find the Least Evil"),
            "title should be read"
        );
        assert_eq!(
            oembed.author_name.as_deref(),
            Some("Lindsay Ellis"),
            "author_name becomes the embed description"
        );
        assert_eq!(
            oembed.thumbnail_url.as_deref(),
            Some("https://i.ytimg.com/vi/zjPRAM0WDgw/hqdefault.jpg"),
            "thumbnail_url should be read"
        );
    }

    #[test]
    fn reads_the_fields_the_vx_twitter_api_answers_with() {
        let tweet: VxTweet = serde_json::from_str(
            r#"{"date":"Sun Sep 20 09:08:40 +0000 2026",
                "date_epoch":1789895320,
                "hasMedia":false,
                "likes":1660,
                "text":"This is SO inspiring",
                "user_name":"What Flavour is it this Month",
                "user_screen_name":"Coltyn_x",
                "user_profile_image_url":"https://pbs.twimg.com/profile_images/1/H8XdbB5N_normal.jpg",
                "media_extended":[{"type":"video",
                    "url":"https://video.twimg.com/a.mp4",
                    "thumbnail_url":"https://pbs.twimg.com/b.jpg"}]}"#,
        )
        .expect("the sample tweet response should parse");

        assert_eq!(
            tweet.date_epoch,
            Some(1_789_895_320),
            "date_epoch is in seconds and gets scaled to milliseconds"
        );
        assert_eq!(
            tweet.user_name.as_deref(),
            Some("What Flavour is it this Month"),
            "user_name should be read"
        );
        assert_eq!(
            tweet.user_screen_name.as_deref(),
            Some("Coltyn_x"),
            "user_screen_name should be read"
        );
        assert_eq!(
            tweet.text.as_deref(),
            Some("This is SO inspiring"),
            "text becomes the embed description"
        );
        assert_eq!(
            tweet
                .media_extended
                .unwrap_or_default()
                .into_iter()
                .find_map(|media| media.thumbnail_url.or(media.url))
                .as_deref(),
            Some("https://pbs.twimg.com/b.jpg"),
            "a video's thumbnail should win over its mp4"
        );
        assert_eq!(
            tweet
                .user_profile_image_url
                .map(|avatar_url| avatar_url.replace("_normal.", "_400x400."))
                .as_deref(),
            Some("https://pbs.twimg.com/profile_images/1/H8XdbB5N_400x400.jpg"),
            "the 48 pixel avatar should be swapped for the large one"
        );
    }

    #[tokio::test]
    async fn oversized_html_is_rejected() {
        // Build an HTML document comfortably larger than the 1 MB cap.
        let mut html = String::from(r#"<meta property="og:title" content="Too Big">"#);
        html.push_str(&"<!-- padding -->".repeat(1024 * 1024 / 10));
        let base = spawn_test_server(move |_base| {
            vec![("/", "text/html; charset=utf-8", html.into_bytes())]
        })
        .await;

        let client = reqwest::Client::new();
        assert!(
            build_embed(&client, &format!("{base}/")).await.is_none(),
            "HTML larger than the size cap should be rejected rather than parsed"
        );
    }

    // --- who an upload is attributed to ---

    fn headers_from(pairs: &[(&str, &str)]) -> HeaderMap {
        let mut headers = HeaderMap::new();
        for (name, value) in pairs {
            headers.insert(
                axum::http::HeaderName::from_str(name).expect("bad header name"),
                value.parse().expect("bad header value"),
            );
        }
        headers
    }

    fn test_state(secret: &str) -> Mutex<AppState> {
        Mutex::new(AppState {
            secret_key: secret.as_bytes().to_vec(),
        })
    }

    #[test]
    fn reads_the_session_out_of_the_sid_cookie() {
        let headers = headers_from(&[("cookie", "other=1; sid=abc123; another=2")]);
        assert_eq!(
            session_id_from_cookie(&headers).as_deref(),
            Some("abc123"),
            "the sid cookie should be found among the others"
        );
    }

    #[test]
    fn ignores_cookies_that_merely_end_in_sid() {
        let headers = headers_from(&[("cookie", "notsid=abc123")]);
        assert_eq!(
            session_id_from_cookie(&headers),
            None,
            "only a cookie named exactly sid should count"
        );
    }

    // The session id is one comma separated field among several in the question
    // put to Lamdera, so a comma in it would let the caller write the fields on
    // either side and claim any size or image dimensions it liked.
    #[test]
    fn refuses_a_session_containing_a_comma() {
        let headers = headers_from(&[("cookie", "sid=abc,999,,1,1")]);
        assert_eq!(
            session_id_from_cookie(&headers),
            None,
            "a session id that could forge extra fields should be refused"
        );
    }

    // An empty session id is what tells Lamdera the upload was the backend's
    // own, so `sid=` must not be read as a session or anybody at all could
    // upload without one.
    #[test]
    fn refuses_an_empty_session() {
        for cookie in ["sid=", "sid=   ", "other=1; sid=; another=2"] {
            let headers = headers_from(&[("cookie", cookie)]);
            assert_eq!(
                session_id_from_cookie(&headers),
                None,
                "an empty sid cookie should not be read as a session"
            );
            assert!(
                uploader(&test_state("the-secret"), &headers).is_none(),
                "an empty sid cookie should not be allowed to upload as the backend"
            );
        }
    }

    #[test]
    fn a_browser_uploads_as_the_session_in_its_cookie() {
        let state = test_state("the-secret");
        let headers = headers_from(&[("cookie", "sid=abc123")]);
        match uploader(&state, &headers) {
            Some(Uploader::Session(session_id)) => assert_eq!(session_id, "abc123"),
            _ => panic!("a request carrying a sid cookie should upload as that session"),
        }
    }

    #[test]
    fn the_server_secret_uploads_as_the_backend() {
        let state = test_state("the-secret");
        let headers = headers_from(&[("x-secret-key", "the-secret")]);
        assert!(
            matches!(uploader(&state, &headers), Some(Uploader::Backend)),
            "the secret key is how the backend identifies itself"
        );
    }

    #[test]
    fn a_wrong_secret_does_not_upload_as_the_backend() {
        let state = test_state("the-secret");
        let headers = headers_from(&[("x-secret-key", "not-the-secret")]);
        assert!(
            uploader(&state, &headers).is_none(),
            "a wrong secret with no cookie should not be allowed to upload at all"
        );
    }

    #[test]
    fn an_unidentified_request_cannot_upload() {
        let state = test_state("the-secret");
        assert!(
            uploader(&state, &HeaderMap::new()).is_none(),
            "a request with neither a cookie nor the secret should be refused"
        );
    }

    // --- the origin check ---

    // Serve a route behind `require_allowed_origin` and report what it answers.
    async fn origin_check_status(origin: Option<&str>) -> StatusCode {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
            .await
            .expect("failed to bind test server");
        let base = format!("http://{}", listener.local_addr().unwrap());

        let router = Router::new()
            .route("/file/upload", post(|| async { "uploaded" }))
            .layer(axum::middleware::from_fn(require_allowed_origin));

        tokio::spawn(async move {
            let _ = axum::serve(listener, router).await;
        });

        let mut request = reqwest::Client::new().post(format!("{base}/file/upload"));
        if let Some(origin2) = origin {
            request = request.header("Origin", origin2);
        }
        request.send().await.expect("request failed").status()
    }

    #[tokio::test]
    async fn accepts_requests_from_the_app() {
        assert_eq!(
            origin_check_status(Some(allowed_origin())).await,
            StatusCode::OK,
            "the app's own origin should be allowed through"
        );
    }

    // Without this a third party page could POST here and the browser would
    // attach the sid cookie on its behalf.
    #[tokio::test]
    async fn rejects_requests_from_other_sites() {
        assert_eq!(
            origin_check_status(Some("https://evil.example")).await,
            StatusCode::FORBIDDEN,
            "an upload from somebody else's page should be refused"
        );
    }

    // Our own backend calls these endpoints server to server, where there is no
    // origin and no cookie for anyone to have ridden on.
    #[tokio::test]
    async fn allows_requests_that_are_not_from_a_browser() {
        assert_eq!(
            origin_check_status(None).await,
            StatusCode::OK,
            "a request without an Origin header should be allowed through"
        );
    }

    fn create_dir_if_missing(path: String) {
        match fs::exists(&path) {
            Ok(true) => (),
            _ => {
                let _ = fs::create_dir(&path);
            }
        }
    }

    // Clear out both copies of a test backup. A run that failed partway through leaves files
    // behind, and without this the next run would be reporting on those rather than on itself.
    fn remove_test_backup(filename: &str) {
        for dir in [SERVER_BACKUPS_PATH, BUCKET_BACKUPS_PATH] {
            let path = String::from(dir) + filename;
            let _ = fs::remove_file(format!("{path}.part"));
            let _ = fs::remove_file(path);
        }
    }

    // Where the file endpoints read from and the upload endpoints write to.
    fn create_storage_dir() {
        create_dir_if_missing(String::from("./var"));
        create_dir_if_missing(String::from("./var/lib"));
        create_dir_if_missing(String::from("./var/lib/atchat"));
        create_dir_if_missing(String::from("./var/lib/atchat/storage"));
    }

    // Put a file where the endpoint looks for it and ask for it back, so the
    // tests below can read the headers it came with. Each caller passes its own
    // hash, which is the filename, so the two never tread on each other.
    async fn get_stored_file(
        hash: &str,
        content_type_index: String,
        bytes: &[u8],
    ) -> http::Response<Body> {
        create_storage_dir();
        fs::write(filepath(hash), bytes).expect("failed to write the file to serve");

        let response = get_file_endpoint(
            Path((content_type_index, hash.to_string())),
            HeaderMap::new(),
        )
        .await;

        let _ = fs::remove_file(filepath(hash));

        response
    }

    fn content_security_policy(response: &http::Response<Body>) -> Option<&str> {
        response
            .headers()
            .get("Content-Security-Policy")
            .and_then(|value| value.to_str().ok())
    }

    fn index_of_content_type(content_type: &str) -> usize {
        content_types::CONTENT_TYPES
            .iter()
            .position(|candidate| *candidate == content_type)
            .unwrap_or_else(|| panic!("the content type list should contain {content_type}"))
    }

    // The content type is whatever the url asked for, so any upload can be
    // fetched back as html from at-chat.app itself. Without the sandbox its
    // script would run with the sid cookie and the app's storage in reach.
    #[tokio::test]
    async fn a_file_served_as_html_is_sandboxed() {
        let html_index = content_types::CONTENT_TYPES
            .iter()
            .position(|content_type| content_type.starts_with("text/html"))
            .expect("the content type list should contain text/html");

        let response = get_stored_file(
            "sandboxedHtmlFile",
            html_index.to_string(),
            b"<script>alert(document.cookie)</script>",
        )
        .await;

        assert_eq!(
            content_security_policy(&response),
            Some("sandbox"),
            "a file served as html should be sandboxed out of the app's origin"
        );
    }

    #[tokio::test]
    async fn a_stored_file_is_streamed_with_its_length() {
        create_storage_dir();
        fs::write(filepath("streamedFile"), b"zip bytes")
            .expect("failed to write the file to serve");

        let response = get_file_endpoint(
            Path((
                index_of_content_type("application/zip").to_string(),
                String::from("streamedFile"),
            )),
            HeaderMap::new(),
        )
        .await;
        let headers = response.headers().clone();
        let body = axum::body::to_bytes(response.into_body(), usize::MAX)
            .await
            .expect("the body should be readable");
        let _ = fs::remove_file(filepath("streamedFile"));

        assert_eq!(
            headers
                .get("Content-Length")
                .and_then(|value| value.to_str().ok()),
            Some("9")
        );
        assert_eq!(&body[..], b"zip bytes");
    }

    async fn get_range(hash: &str, headers: &[(&str, &str)]) -> (StatusCode, HeaderMap, Bytes) {
        create_storage_dir();
        fs::write(filepath(hash), b"0123456789").expect("failed to write the file to serve");
        let mut header_map = HeaderMap::new();
        for (name, value) in headers {
            header_map.insert(
                http::HeaderName::from_bytes(name.as_bytes()).unwrap(),
                value.parse().unwrap(),
            );
        }
        let response = get_file_endpoint(
            Path((
                index_of_content_type("application/zip").to_string(),
                hash.to_string(),
            )),
            header_map,
        )
        .await;
        let status = response.status();
        let response_headers = response.headers().clone();
        let body = axum::body::to_bytes(response.into_body(), usize::MAX)
            .await
            .expect("the body should be readable");
        let _ = fs::remove_file(filepath(hash));
        (status, response_headers, body)
    }

    fn header<'a>(headers: &'a HeaderMap, name: &str) -> Option<&'a str> {
        headers.get(name).and_then(|value| value.to_str().ok())
    }

    // What a browser asks for when it resumes a download that stopped partway.
    #[tokio::test]
    async fn a_download_can_be_resumed_from_where_it_stopped() {
        let (status, headers, body) = get_range(
            "resumedFile",
            &[("Range", "bytes=4-"), ("If-Range", "\"resumedFile\"")],
        )
        .await;

        assert_eq!(status, StatusCode::PARTIAL_CONTENT);
        assert_eq!(header(&headers, "Content-Range"), Some("bytes 4-9/10"));
        assert_eq!(header(&headers, "Content-Length"), Some("6"));
        assert_eq!(&body[..], b"456789");
    }

    #[tokio::test]
    async fn a_range_with_an_end_is_served_up_to_it() {
        let (status, headers, body) = get_range("rangeWithEnd", &[("Range", "bytes=2-4")]).await;

        assert_eq!(status, StatusCode::PARTIAL_CONTENT);
        assert_eq!(header(&headers, "Content-Range"), Some("bytes 2-4/10"));
        assert_eq!(&body[..], b"234");
    }

    #[tokio::test]
    async fn a_resume_of_another_file_gets_the_whole_file() {
        let (status, _, body) = get_range(
            "notTheSameFile",
            &[("Range", "bytes=4-"), ("If-Range", "\"someOtherFile\"")],
        )
        .await;

        assert_eq!(status, StatusCode::OK);
        assert_eq!(&body[..], b"0123456789");
    }

    #[tokio::test]
    async fn a_range_past_the_end_is_refused() {
        let (status, headers, _) = get_range("rangePastEnd", &[("Range", "bytes=10-")]).await;

        assert_eq!(status, StatusCode::RANGE_NOT_SATISFIABLE);
        assert_eq!(header(&headers, "Content-Range"), Some("bytes */10"));
    }

    #[tokio::test]
    async fn the_last_bytes_of_a_file_can_be_asked_for() {
        let (status, _, body) = get_range("suffixRange", &[("Range", "bytes=-3")]).await;

        assert_eq!(status, StatusCode::PARTIAL_CONTENT);
        assert_eq!(&body[..], b"789");
    }

    #[tokio::test]
    async fn hashing_writer_hashes_what_it_writes() {
        let mut writer = HashingWriter {
            inner: Vec::new(),
            hasher: Sha224::new(),
            written: 0,
        };
        writer.write_all(b"some ").await.unwrap();
        writer.write_all(b"bytes").await.unwrap();

        assert_eq!(writer.written, 10);
        assert_eq!(
            base64_encode(&writer.hasher.finalize()),
            hash_bytes(&Bytes::from_static(b"some bytes"))
        );
        assert_eq!(writer.inner, b"some bytes");
    }

    // --- encrypted uploads ---

    fn encrypted_body(thumbnail: &[u8], file: &[u8]) -> Bytes {
        let mut body: Vec<u8> = Vec::new();
        body.extend_from_slice(&u32::try_from(thumbnail.len()).unwrap().to_be_bytes());
        body.extend_from_slice(thumbnail);
        body.extend_from_slice(file);
        Bytes::from(body)
    }

    fn split_parts(thumbnail: &[u8], file: &[u8]) -> Option<(Vec<u8>, Vec<u8>)> {
        split_encrypted_upload(&encrypted_body(thumbnail, file))
            .map(|(thumbnail2, file2)| (thumbnail2.to_vec(), file2.to_vec()))
    }

    #[test]
    fn an_upload_splits_back_into_the_thumbnail_and_the_file() {
        assert_eq!(
            split_parts(b"thumb", b"the file"),
            Some((b"thumb".to_vec(), b"the file".to_vec())),
            "the thumbnail is what its length says and the file is the rest"
        );
    }

    // A length of zero is how the client says it had no thumbnail to send, which
    // is every video and any image small enough not to need one.
    #[test]
    fn an_upload_with_no_thumbnail_is_all_file() {
        assert_eq!(
            split_parts(b"", b"the file"),
            Some((Vec::new(), b"the file".to_vec())),
            "a length of zero should leave the whole body as the file"
        );
    }

    #[test]
    fn a_body_too_short_to_hold_a_length_is_refused() {
        assert_eq!(
            split_encrypted_upload(&Bytes::from_static(b"abc")),
            None,
            "a body with no room for the length should not be read as an upload"
        );
    }

    // The length is the only thing saying where the thumbnail ends, so one that
    // runs past the body has to be refused rather than clamped.
    #[test]
    fn a_thumbnail_longer_than_the_body_is_refused() {
        let mut body: Vec<u8> = Vec::new();
        body.extend_from_slice(&100u32.to_be_bytes());
        body.extend_from_slice(b"only a few bytes");

        assert_eq!(
            split_encrypted_upload(&Bytes::from(body)),
            None,
            "a thumbnail that runs past the end of the body should be refused"
        );
    }

    #[test]
    fn a_thumbnail_length_that_cannot_be_a_size_is_refused() {
        let mut body: Vec<u8> = Vec::new();
        body.extend_from_slice(&u32::MAX.to_be_bytes());
        body.extend_from_slice(b"a file");

        assert_eq!(
            split_encrypted_upload(&Bytes::from(body)),
            None,
            "a length that cannot fit the body should be refused rather than wrap"
        );
    }

    fn png_chunk(kind: &[u8; 4], data: &[u8]) -> Vec<u8> {
        let mut crc: u32 = 0xFFFF_FFFF;
        for byte in kind.iter().chain(data) {
            crc ^= u32::from(*byte);
            for _ in 0..8 {
                crc = if crc & 1 == 1 {
                    (crc >> 1) ^ 0xEDB8_8320
                } else {
                    crc >> 1
                };
            }
        }

        let mut chunk: Vec<u8> = Vec::new();
        chunk.extend_from_slice(&u32::try_from(data.len()).unwrap().to_be_bytes());
        chunk.extend_from_slice(kind);
        chunk.extend_from_slice(data);
        chunk.extend_from_slice(&(!crc).to_be_bytes());
        chunk
    }

    // A png this small claims to be 20000 by 20000, which would take 1.6 GB to decode.
    // It has no pixel data to decode, so being reported as an image at all means
    // only its header was read, which is all that may happen before Lamdera has
    // said the upload is allowed.
    #[test]
    fn an_upload_is_measured_without_being_decoded() {
        let mut header: Vec<u8> = Vec::new();
        header.extend_from_slice(&20000u32.to_be_bytes());
        header.extend_from_slice(&20000u32.to_be_bytes());
        header.extend_from_slice(&[8, 6, 0, 0, 0]);

        let mut png: Vec<u8> = b"\x89PNG\r\n\x1a\n".to_vec();
        png.extend(png_chunk(b"IHDR", &header));
        png.extend(png_chunk(b"IDAT", b"not pixels"));
        png.extend(png_chunk(b"IEND", b""));

        match probe_upload(&Bytes::from(png)) {
            ProbedUpload::Image(ImageFormat::Png, metadata) => {
                assert_eq!(metadata.image_size, (20000, 20000));
            }
            _ => panic!("the png should have been measured from its header"),
        }
    }

    #[test]
    fn a_large_upload_is_decoded_into_a_thumbnail() {
        let mut png: Vec<u8> = Vec::new();
        image::DynamicImage::new_rgba8(2000, 700)
            .write_to(&mut std::io::Cursor::new(&mut png), ImageFormat::Png)
            .unwrap();
        let png2 = Bytes::from(png);

        match probe_upload(&png2) {
            ProbedUpload::Image(format, metadata) => {
                assert_eq!(metadata.image_size, (2000, 700));
                let thumbnail = encode_thumbnail(&png2, format, Orientation::NoTransforms)
                    .expect("a thumbnail should have been made");
                assert_eq!(
                    ImageReader::new(std::io::Cursor::new(thumbnail))
                        .with_guessed_format()
                        .unwrap()
                        .into_dimensions()
                        .unwrap(),
                    (1714, 600)
                );
            }
            ProbedUpload::NotImage(_) => panic!("the png should have been read as an image"),
        }
    }

    // Storing writes to the same directory the file endpoints read from, so each
    // test picks its own hash and clears up after itself.
    async fn store_encrypted(hash: &str, thumbnail: &[u8], file: &[u8]) -> Response<String> {
        create_storage_dir();

        store_encrypted_upload(
            hash,
            &Bytes::copy_from_slice(thumbnail),
            &Bytes::copy_from_slice(file),
        )
        .await
    }

    fn forget_stored(hash: &str) {
        let _ = fs::remove_file(filepath(hash));
        let _ = fs::remove_file(thumbnail_filepath(hash));
    }

    fn owned(hashes: &[&str]) -> Vec<String> {
        hashes.iter().map(|hash| hash.to_string()).collect()
    }

    #[tokio::test]
    async fn deleting_files_answers_before_the_files_are_gone() {
        let response = delete_files_endpoint(Json(owned(&["neverStoredEither"]))).await;

        assert_eq!(response.status(), StatusCode::OK);
    }

    #[tokio::test]
    async fn deleting_files_removes_them_and_their_thumbnails() {
        create_storage_dir();
        fs::write(filepath("deleteWithThumbnail"), b"a file").unwrap();
        fs::write(thumbnail_filepath("deleteWithThumbnail"), b"a thumbnail").unwrap();
        fs::write(filepath("deleteWithoutThumbnail"), b"a file").unwrap();

        let not_deleted =
            delete_stored_files(owned(&["deleteWithThumbnail", "deleteWithoutThumbnail"])).await;

        assert!(not_deleted.is_empty());
        assert!(!fs::exists(filepath("deleteWithThumbnail")).unwrap());
        assert!(!fs::exists(thumbnail_filepath("deleteWithThumbnail")).unwrap());
        assert!(!fs::exists(filepath("deleteWithoutThumbnail")).unwrap());
    }

    #[tokio::test]
    async fn deleting_a_file_that_is_already_gone_counts_as_deleted() {
        create_storage_dir();

        assert!(
            delete_stored_files(owned(&["neverStored"]))
                .await
                .is_empty()
        );
    }

    #[tokio::test]
    async fn deleting_files_refuses_hashes_that_are_not_filenames() {
        create_storage_dir();
        fs::write("./var/lib/atchat/secret", b"not a stored file").unwrap();

        let not_deleted = delete_stored_files(owned(&["../secret", "", "."])).await;
        let still_there = fs::exists("./var/lib/atchat/secret").unwrap();
        let _ = fs::remove_file("./var/lib/atchat/secret");

        assert_eq!(not_deleted, vec!["../secret", "", "."]);
        assert!(still_there);
    }

    #[tokio::test]
    async fn an_encrypted_file_and_its_thumbnail_are_stored_under_the_same_hash() {
        let hash = "encryptedWithThumbnail";
        forget_stored(hash);

        let response = store_encrypted(hash, b"the thumbnail", b"the file").await;
        let stored_file = fs::read(filepath(hash));
        let stored_thumbnail = fs::read(thumbnail_filepath(hash));
        forget_stored(hash);

        assert_eq!(response.status(), StatusCode::OK);
        assert_eq!(
            stored_file.ok(),
            Some(b"the file".to_vec()),
            "the file should be stored under its hash"
        );
        assert_eq!(
            stored_thumbnail.ok(),
            Some(b"the thumbnail".to_vec()),
            "the thumbnail should be stored under the file's hash rather than one of its own"
        );
    }

    #[tokio::test]
    async fn an_encrypted_file_can_be_stored_without_a_thumbnail() {
        let hash = "encryptedWithoutThumbnail";
        forget_stored(hash);

        let response = store_encrypted(hash, b"", b"the file").await;
        let stored_thumbnail_exists = fs::exists(thumbnail_filepath(hash)).unwrap_or(false);
        forget_stored(hash);

        assert_eq!(response.status(), StatusCode::OK);
        assert!(
            !stored_thumbnail_exists,
            "sending no thumbnail should not leave an empty one behind"
        );
    }

    // The thumbnail is stored under the file's hash, so accepting a second one
    // would change what everyone sees of a file that is already there.
    #[tokio::test]
    async fn a_second_thumbnail_for_the_same_file_is_refused() {
        let hash = "encryptedThumbnailTwice";
        forget_stored(hash);

        let first = store_encrypted(hash, b"the thumbnail", b"the file").await;
        let second = store_encrypted(hash, b"a replacement", b"the file").await;
        let stored_thumbnail = fs::read(thumbnail_filepath(hash));
        forget_stored(hash);

        assert_eq!(first.status(), StatusCode::OK);
        assert_eq!(
            second.status(),
            StatusCode::CONFLICT,
            "a file that already has a thumbnail should not take another"
        );
        assert_eq!(
            stored_thumbnail.ok(),
            Some(b"the thumbnail".to_vec()),
            "the thumbnail that was already stored should be left alone"
        );
    }

    // Sending the file again without a thumbnail is not an attempt to replace
    // one, so there is nothing to refuse.
    #[tokio::test]
    async fn a_file_that_is_already_stored_can_be_sent_again() {
        let hash = "encryptedStoredTwice";
        forget_stored(hash);

        let first = store_encrypted(hash, b"", b"the file").await;
        let second = store_encrypted(hash, b"", b"the file").await;
        forget_stored(hash);

        assert_eq!(first.status(), StatusCode::OK);
        assert_eq!(second.status(), StatusCode::OK);
    }

    // Both of these are answered before the upload is authorised, so they can be
    // driven through the endpoint itself without an rpc to answer them.
    async fn upload_encrypted_status(body: Bytes) -> StatusCode {
        let request = Request::builder()
            .method("POST")
            .uri("/file/upload-encrypted")
            .header("cookie", "sid=abc123")
            .body(Body::from(body))
            .unwrap();

        upload_encrypted_endpoint(State(Arc::new(test_state("the-secret"))), request)
            .await
            .status()
    }

    #[tokio::test]
    async fn a_body_that_is_not_an_upload_is_refused() {
        assert_eq!(
            upload_encrypted_status(Bytes::from_static(b"ab")).await,
            StatusCode::BAD_REQUEST,
            "a body that isn't a length followed by a thumbnail and a file should be refused"
        );
    }

    // An encrypted thumbnail cannot be decoded to check it is one, so its size is
    // the only thing standing between the store and whatever a caller sends.
    #[tokio::test]
    async fn an_oversized_thumbnail_is_refused() {
        let thumbnail = vec![0u8; MAX_ENCRYPTED_THUMBNAIL_BYTES + 1];

        assert_eq!(
            upload_encrypted_status(encrypted_body(&thumbnail, b"the file")).await,
            StatusCode::PAYLOAD_TOO_LARGE,
            "a thumbnail past the limit should be refused"
        );
    }

    // Safari's pdf viewer is an html document that cannot draw anything without
    // script, so pdfs are served with script allowed. The origin stays opaque,
    // which is what keeps the app out of that script's reach.
    #[tokio::test]
    async fn a_pdf_is_allowed_the_script_its_viewer_is_built_from() {
        let response = get_stored_file(
            "sandboxedPdfFile",
            index_of_content_type("application/pdf").to_string(),
            b"%PDF-1.4",
        )
        .await;

        assert_eq!(
            content_security_policy(&response),
            Some("sandbox allow-scripts"),
            "a pdf should keep the sandbox but be allowed the script its viewer needs"
        );
    }

    // The one combination that would undo all of this: `allow-scripts` beside
    // `allow-same-origin` puts the file back on at-chat.app's own origin with
    // script in hand, which is the exploit these headers exist to close. No entry
    // in the list may be served that way, whatever else changes here.
    #[test]
    fn no_content_type_is_served_back_on_the_apps_origin() {
        for content_type in content_types::CONTENT_TYPES {
            let csp = sandbox_csp(content_type);

            assert!(
                csp == "sandbox" || csp.starts_with("sandbox "),
                "{content_type} is served with {csp}, which does not sandbox it"
            );
            assert!(
                !csp.contains("allow-same-origin"),
                "{content_type} is served with {csp}, which hands it back the app's origin"
            );
        }
    }

    // The sandbox is picked from the content type in the url, so a browser that
    // sniffed a different type out of the bytes would be rendering something
    // other than what that choice was made for.
    #[tokio::test]
    async fn a_served_file_is_not_sniffed() {
        let response = get_stored_file(
            "unsniffedFile",
            index_of_content_type("image/png").to_string(),
            b"not really a png",
        )
        .await;

        assert_eq!(
            response
                .headers()
                .get("X-Content-Type-Options")
                .and_then(|value| value.to_str().ok()),
            Some("nosniff"),
            "the browser should be told not to look for a type of its own"
        );
    }

    // This response carries no content type at all, so the browser picks one by
    // looking at the bytes and can arrive at html without being asked to.
    #[tokio::test]
    async fn a_file_with_no_content_type_to_send_is_sandboxed() {
        let response = get_stored_file(
            "sandboxedSniffedFile",
            (content_types::CONTENT_TYPES.len() + 1).to_string(),
            b"<script>alert(document.cookie)</script>",
        )
        .await;

        assert!(
            response.headers().get("Content-Type").is_none(),
            "an out of range index should be what leaves the content type unset"
        );
        assert_eq!(
            content_security_policy(&response),
            Some("sandbox"),
            "a file with no declared type should be sandboxed as well"
        );
        assert_eq!(
            response
                .headers()
                .get("X-Content-Type-Options")
                .and_then(|value| value.to_str().ok()),
            Some("nosniff"),
            "with no type declared, this is what stops the browser picking one"
        );
    }

    // A backup arrives in pieces and is written out as the pieces come in, so it can stop
    // partway in a way a body collected up front never could. What is left behind when it does
    // would be a file named like every other backup, holding however much of one arrived, and
    // nothing downstream would have any way of telling.
    #[tokio::test]
    async fn an_upload_that_stops_partway_leaves_no_backup() {
        create_storage_dir();
        let filename = "backend-export-test-incomplete.bin";
        remove_test_backup(filename);

        let chunks: Vec<std::io::Result<Bytes>> = vec![
            Ok(Bytes::from_static(b"the first part of a backup")),
            Err(std::io::Error::other("the upload stopped here")),
        ];

        let response = post_backup_endpoint(
            Path(filename.to_owned()),
            Body::from_stream(futures_util::stream::iter(chunks)),
        )
        .await;

        assert_eq!(
            response.status(),
            StatusCode::BAD_REQUEST,
            "an upload that stopped partway should not be answered as though it worked"
        );

        for dir in [SERVER_BACKUPS_PATH, BUCKET_BACKUPS_PATH] {
            let path = String::from(dir) + filename;
            assert!(
                !fs::exists(&path).unwrap_or(false),
                "part of a backup should not be left under the name of a whole one in {dir}"
            );
            assert!(
                !fs::exists(format!("{path}.part")).unwrap_or(false),
                "the unfinished file should have been cleared away from {dir} as well"
            );
        }
    }

    // The two copies are the whole point of the endpoint: one on the server and one on the
    // bucket, so that losing either leaves a backup behind. The body here is bigger than the
    // buffer the writes go through and arrives in several pieces, which is what the server sees
    // from a real upload.
    #[tokio::test]
    async fn a_backup_is_written_to_both_places() {
        create_storage_dir();
        let filename = "backend-export-test-written.bin";
        remove_test_backup(filename);

        let pieces = [
            vec![b'a'; BACKUP_WRITE_BUFFER_BYTES - 1],
            vec![b'b'; BACKUP_WRITE_BUFFER_BYTES + 1],
            vec![b'c'; 100],
        ];
        let whole: Vec<u8> = pieces.concat();
        let chunks: Vec<std::io::Result<Bytes>> = pieces
            .iter()
            .map(|piece| Ok(Bytes::from(piece.clone())))
            .collect();

        let response = post_backup_endpoint(
            Path(filename.to_owned()),
            Body::from_stream(futures_util::stream::iter(chunks)),
        )
        .await;

        assert_eq!(
            response.status(),
            StatusCode::OK,
            "writing a backup to both places should report that it worked"
        );

        for dir in [SERVER_BACKUPS_PATH, BUCKET_BACKUPS_PATH] {
            let path = String::from(dir) + filename;
            assert_eq!(
                fs::read(&path).ok().as_ref(),
                Some(&whole),
                "the backup in {dir} should be every byte that was uploaded"
            );
        }

        remove_test_backup(filename);
    }

    // When s3fs fails to upload a backup, the bucket is given another go from the server's copy.
    #[tokio::test]
    async fn the_servers_backup_can_be_copied_to_the_bucket() {
        create_storage_dir();
        let _ = fs::create_dir(SERVER_BACKUPS_PATH);
        let _ = fs::create_dir(BUCKET_BACKUPS_PATH);
        let filename = "backend-export-test-copied.bin";
        remove_test_backup(filename);

        let whole = vec![b'd'; BACKUP_WRITE_BUFFER_BYTES * 2 + 7];
        let server_path = String::from(SERVER_BACKUPS_PATH) + filename;
        let bucket_path = String::from(BUCKET_BACKUPS_PATH) + filename;
        fs::write(&server_path, &whole).expect("failed to write the server's copy");

        assert_eq!(
            copy_backup_to_bucket(&server_path, &bucket_path).await,
            Ok(()),
            "copying the server's backup to the bucket should work"
        );
        assert_eq!(
            fs::read(&bucket_path).ok().as_ref(),
            Some(&whole),
            "the bucket's copy should be every byte of the server's"
        );
        assert!(
            !fs::exists(format!("{bucket_path}.part")).unwrap_or(false),
            "the unfinished name should be gone once the copy is published"
        );

        remove_test_backup(filename);
    }

    #[tokio::test]
    async fn a_failed_copy_to_the_bucket_leaves_nothing_behind() {
        create_storage_dir();
        let _ = fs::create_dir(BUCKET_BACKUPS_PATH);
        let filename = "backend-export-test-missing.bin";
        remove_test_backup(filename);

        let bucket_path = String::from(BUCKET_BACKUPS_PATH) + filename;

        assert!(
            copy_backup_to_bucket(
                &(String::from(SERVER_BACKUPS_PATH) + filename),
                &bucket_path
            )
            .await
            .is_err(),
            "copying a server backup that isn't there should fail"
        );
        assert!(
            !fs::exists(&bucket_path).unwrap_or(false),
            "nothing should be published in the bucket"
        );
        assert!(
            !fs::exists(format!("{bucket_path}.part")).unwrap_or(false),
            "the unfinished file should have been cleared away"
        );
    }

    // A backup is the entire backend model and grows every day the server is used, so it is the
    // one upload that has no ceiling. What lifts the ceiling is which extractor the handler
    // takes: a body limit only applies to an endpoint that collects its body into memory, and
    // this one writes the body out as it arrives. Nothing in the handler's signature says that
    // out loud and nothing else checks it, so a body over the limit goes through the route as
    // the router builds it. The limit here is a tiny stand in for the real one, and the second
    // route is what says the limit was really in force rather than never applied at all.
    #[tokio::test]
    async fn a_backup_is_not_held_to_the_body_limit() {
        create_storage_dir();
        let backup_name = "backend-export-test-over-the-limit.bin";
        remove_test_backup(backup_name);

        const TEST_BODY_LIMIT: usize = 1024;
        let body = vec![b'z'; TEST_BODY_LIMIT * 8];

        let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
            .await
            .expect("failed to bind test server");
        let base = format!("http://{}", listener.local_addr().unwrap());

        let router = Router::new()
            .route(
                "/file/internal/upload-backup/{filename}",
                post(post_backup_endpoint),
            )
            .route(
                "/collects-its-body",
                post(|body: Bytes| async move { body.len().to_string() }),
            )
            .layer(DefaultBodyLimit::max(TEST_BODY_LIMIT));

        tokio::spawn(async move {
            let _ = axum::serve(listener, router).await;
        });

        let client = reqwest::Client::new();

        assert_eq!(
            client
                .post(format!("{base}/collects-its-body"))
                .body(body.clone())
                .send()
                .await
                .expect("request failed")
                .status(),
            StatusCode::PAYLOAD_TOO_LARGE,
            "an endpoint that collects its body should still be refused a body over the limit"
        );

        assert_eq!(
            client
                .post(format!("{base}/file/internal/upload-backup/{backup_name}"))
                .body(body.clone())
                .send()
                .await
                .expect("request failed")
                .status(),
            StatusCode::OK,
            "a backup over the body limit should still be taken"
        );

        for dir in [SERVER_BACKUPS_PATH, BUCKET_BACKUPS_PATH] {
            let path = String::from(dir) + backup_name;
            assert_eq!(
                fs::read(&path).ok().as_ref(),
                Some(&body),
                "the backup in {dir} should be every byte that was uploaded"
            );
        }

        remove_test_backup(backup_name);
    }
}
