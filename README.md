# CX examples

Language samples and small applications for the CX compiler and runtime. The
examples cover declarations, expressions, generic specialization, cooperative
tasks, dependency injection, and scoped allocation arenas.

Each executable has a top-level `Main` returning `void` or `int`, with either
no parameters or one `string[] args` parameter. An integer result becomes the
process exit code.

## Examples

| Example | What it demonstrates |
| --- | --- |
| [00-hello-world](00-hello-world/HelloWorld.cx) | Imports, console output, and `Main(string[] args)` |
| [01-classes](01-classes/Classes.cx) | Classes, structs, interfaces, abstract members, inheritance, and overrides |
| [02-enums-and-switch](02-enums-and-switch/EnumsAndSwitch.cx) | Enum values and `switch` dispatch |
| [03-arrays-and-loops](03-arrays-and-loops/ArraysAndLoops.cx) | Array allocation, indexing, `for`, `foreach`, and `break` |
| [04-properties](04-properties/Properties.cx) | A mutable property with getter/setter storage |
| [05-expressions](05-expressions/Expressions.cx) | Arithmetic, bitwise, conditional, and null-coalescing expressions |
| [06-generics](06-generics/Generics.cx) | Inferred and explicit generic calls, closed function specialization with fallback, arrays, constructed types, and generic class methods |
| [07-gradebook](07-gradebook/Gradebook.cx) | A score report with arrays, iteration, calculated results, and a static managed root under allocation pressure |
| [08-operator-overloading](08-operator-overloading/OperatorOverloading.cx) | Unary, binary, comparison, increment/decrement, and compound-assignment operators on a vector struct |
| [09-concepts](09-concepts/Concepts.cx) | Structural operator requirements and a constrained generic `Max` declaration |
| [10-extensions](10-extensions/Extensions.cx) | Extension methods and a computed extension property |
| [11-coroutines](11-coroutines/Coroutines.cx) | A pending `Task.Delay` driven by `TaskScheduler.RunUntil` |
| [12-dependency-injection](12-dependency-injection/DependencyInjection.cxproj) | Singleton configuration and clock services, scoped repositories, transient reports, and deterministic cleanup |
| [13-memory-arenas](13-memory-arenas/README.md) | Reusable arena scopes, generated JSON mapping, durable response construction, and temporary frame projections |

The concept sample declares a constrained generic function; its `Main` does
not invoke that function. The coroutine sample demonstrates a task and scheduler
join. For a lazy async sequence over socket input, see the separate
[streaming-read example](../cxnet/examples/streaming-read/README.md).

## Requirements and layout

The examples normally sit beside matching compiler and runtime checkouts:

```text
workspace/
  cxc/
  cxcore/
  examples/
```

Building native examples requires:

- `cxc`, CMake **3.31 or newer**, and a supported native toolchain.
- MSVC on Windows, or GCC on Linux.
- A local `cxcore` checkout selected with `--cxcore-dir` or
  `CXCORE_SOURCE_DIR`.

Building the compiler from source also requires the .NET 10 SDK. The memory
arena example additionally needs sibling `cxdata` and
`cxdata-json-generator` checkouts and a built generator executable.

Commands below run from the **workspace root**, one directory above this
repository. Windows commands assume a Visual Studio Developer PowerShell and
the Visual Studio CMake generator.

## Build and run an example

With `cxc` on `PATH`:

```powershell
cxc --compile --cxcore-dir ./cxcore ./examples/00-hello-world/HelloWorld.cx
& ./examples/00-hello-world/.bin/Release/HelloWorld.exe first beta
```

Expected output is `Hello world!`, with exit code 0.

To use the compiler directly from its source checkout instead:

```powershell
dotnet build ./cxc/src/CxCompiler/CxCompiler.csproj -c Debug
dotnet ./cxc/src/CxCompiler/bin/Debug/net10.0/CxCompiler.dll --compile --cxcore-dir ./cxcore ./examples/00-hello-world/HelloWorld.cx
```

The compiler's own Debug configuration is independent of the native program's
configuration. Native builds default to Release; pass `--configuration Debug`
for a native Debug build. Use `dotnet <compiler-DLL>` in place of `cxc` in the
remaining commands when using this source build.

Use a sample's `.cxproj` when it declares project references or generators.
For example, build the dependency-injection application with:

```powershell
cxc --compile --cxcore-dir ./cxcore ./examples/12-dependency-injection/DependencyInjection.cxproj
& ./examples/12-dependency-injection/.bin/Release/DependencyInjection.exe
```

It runs two work units, each with its own scoped repository, and disposes each
repository before starting the next unit.

Generated C and CMake files normally go under the sample's `.obj/` directory.
Binaries go under `.bin/`: Visual Studio places Release executables in
`.bin/Release/`; single-configuration Linux generators place them directly
in `.bin/` without the `.exe` suffix. Use `--output-dir` to select another
generated-source directory. Omitting `--compile` generates native sources
without building them.

## Run the regression subset

The [Windows regression runner](run-regressions.ps1) compiles and executes nine
samples: **00–06, 11, and 12**. It checks exact output and exit code 0, including
arguments supplied to Hello World and the dependency-injection cleanup order.

```powershell
./examples/run-regressions.ps1 -Cxc cxc -CxCoreDir ./cxcore
```

It also accepts a compiler DLL:

```powershell
./examples/run-regressions.ps1 -Cxc ./cxc/src/CxCompiler/bin/Debug/net10.0/CxCompiler.dll -CxCoreDir ./cxcore
```

Pass `-CMake <path-to-cmake>` when CMake is not on `PATH`. Gradebook,
operator overloading, concepts, extensions, and memory arenas are built
individually rather than by this runner.

## Memory arenas and generated JSON

The [memory arena project](13-memory-arenas/MemoryArenas.cxproj) references
`cxcore` and `cxdata` and configures the CXDATA mapping worker. Build the worker
before compiling the application:

```powershell
cxc --compile --cxcore-dir ./cxcore ./cxdata-json-generator/src/JsonGenerator.cxproj
cxc --compile --cxcore-dir ./cxcore ./examples/13-memory-arenas/MemoryArenas.cxproj
& ./examples/13-memory-arenas/.bin/Release/MemoryArenas.exe
```

The checked-in project selects the Windows worker at
`cxdata-json-generator/src/.bin/Release/CxDataJsonGenerator.exe`. For another
build host or generator configuration, update its `generators.executable`
path to the host-native worker you built.

The application reuses one `MemoryArena` for JSON request processing and two
frame projections, constructs its response in `Memory.WithDurable`, and
disposes the arena in `finally`. It checks the decoded response and verifies
that temporary frame work did not mutate durable world state.

Expected output:

```text
{"Count":3,"Customer":"Ada","Id":17,"Total":22}
Frame checksums: 37, 39
```

See the [arena guide](13-memory-arenas/README.md) for the lifetime walkthrough
and the [mapping generator guide](../cxdata-json-generator/README.md) for its
supported mapping profiles.

## Further reading

- [CX language reference](../cxc/docs/language-reference.md)
- [Runtime overview and build instructions](../cxcore/README.md)
- [Dependency-injection contracts](../cxcore/docs/dependency-injection.md)
- [Scoped allocation arena contracts](../cxcore/docs/scoped-allocation-arenas-design.md)
