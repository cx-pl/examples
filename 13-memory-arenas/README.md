# Memory arenas

## Reusable object API

Create one arena, run synchronous work inside it, and dispose it when finished.
Each `Run` clears the temporary allocations while retaining the reserved chunks
for the next call:

```cx
var arena = new MemoryArena(4096u);
try {
    arena.Run(() => { /* temporary work */ });
    arena.Run(() => { /* reuses the retained memory */ });
} finally {
    arena.Dispose();
}
```

Values that need to outlive a `Run` must be copied or created in a durable
allocation context before the callback returns.

This executable shows two synchronous arena uses with different lifetimes:

- `ProcessRequest` parses a JSON request and transforms it inside a reusable
  `MemoryArena`. It creates the response JSON inside `Memory.WithDurable` so
  the returned string remains valid after `Run` resets the arena.
- `RenderFrame` allocates a projection array for each frame. The projected
  points are temporary, while the world array and its entities remain on the
  normal heap. Only a scalar checksum leaves each run.

The example reuses the same arena for the request and two frames, then disposes
it in `finally`. It checks the deserialized response and confirms that frame
processing did not modify the durable world state.

From the workspace root, generate and build it after building the compiler and
the CXDATA mapping generator:

```powershell
$workspace = (Get-Location).Path
dotnet cxc/src/CxCompiler/bin/Release/net10.0/CxCompiler.dll 'examples/13-memory-arenas/MemoryArenas.cxproj'
cmake -S 'examples/13-memory-arenas/.obj' -B 'examples/13-memory-arenas/.build' "-DCXCORE_SOURCE_DIR=$workspace/cxcore" -DCMAKE_BUILD_TYPE=Release
cmake --build 'examples/13-memory-arenas/.build' --config Release
```

With the Windows Visual Studio generator, run
`examples/13-memory-arenas/.bin/Release/MemoryArenas.exe`. With a
single-configuration Linux generator, run
`examples/13-memory-arenas/.bin/MemoryArenas`.

Expected output:

```text
{"Count":3,"Customer":"Ada","Id":17,"Total":22}
Frame checksums: 37, 39
```

The request input and frame data are illustrative. See the runtime's
[arena contracts](../../cxcore/docs/scoped-allocation-arenas-design.md) for
lifetime rules and its [benchmark guide](../../cxcore/benchmarks/README.md) for
memory workload measurements.
