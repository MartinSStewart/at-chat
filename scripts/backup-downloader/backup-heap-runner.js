// build-backup-heap.sh appends this to the compiled BackupHeap.elm, so that the result is a
// single file that can be copied to wherever the exports are and run with node:
//
//     node --expose-gc --max-old-space-size=8000 backup-heap.js <backend export>
//
// Prints, for each part of the model, how much heap it was keeping alive.

const fs = require('node:fs');

const [filePath] = process.argv.slice(2);

if (filePath === undefined || typeof global.gc !== 'function') {
    process.stderr.write('Usage: node --expose-gc --max-old-space-size=8000 backup-heap.js <backend-export .bin>\n');
    process.exit(2);
}

const app = module.exports.Elm.BackupHeap.init({ flags: null });

function toArrayBuffer(buffer) {
    return buffer.byteOffset === 0 && buffer.byteLength === buffer.buffer.byteLength
        ? buffer.buffer
        : buffer.buffer.slice(buffer.byteOffset, buffer.byteOffset + buffer.byteLength);
}

// Several collections, since one full collection can leave garbage that only the next frees.
function heapUsed() {
    for (let i = 0; i < 4; i++) {
        global.gc();
    }
    return process.memoryUsage().heapUsed;
}

const mb = bytes => (bytes / 1024 / 1024).toFixed(1).padStart(9) + ' MB';

let emptyHeap = 0;
let previous = 0;
const rows = [];

app.ports.toJs.subscribe(request => {
    if (request.tag === 'readFile') {
        emptyHeap = heapUsed();
        process.stderr.write(`Decoding ${filePath}...\n`);
        let buffer = fs.readFileSync(filePath);
        const view = new DataView(toArrayBuffer(buffer));
        buffer = null;
        setTimeout(() => app.ports.fileFromJs.send(view), 0);
    }
    else if (request.tag === 'measure') {
        setTimeout(() => {
            const used = heapUsed();
            if (request.label === 'whole model') {
                process.stdout.write(`Whole model: ${mb(used - emptyHeap)} of heap (rss ${mb(process.memoryUsage().rss)})\n\n`);
            }
            else {
                rows.push([request.label, previous - used]);
                process.stderr.write(`  ${request.label}\n`);
            }
            previous = used;
            app.ports.measuredFromJs.send(null);
        }, 0);
    }
    else if (request.tag === 'finish') {
        if (!request.succeeded) {
            process.stderr.write(request.text + '\n');
            process.exitCode = 1;
            return;
        }
        rows.push(['(the rest)', previous - emptyHeap]);
        rows.sort((a, b) => b[1] - a[1]);
        process.stdout.write('Heap each part was keeping alive, biggest first:\n');
        for (const [label, bytes] of rows) {
            process.stdout.write(`  ${label.padEnd(42)}${mb(bytes)}\n`);
        }
    }
});
