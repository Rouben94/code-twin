#if TCXAESHELL15
using Microsoft.VisualStudio.Shell;

// TcXaeShell 15.0 (VS 2017) ships neither System.Text.Json nor its dependencies, nor the binding redirects TcXaeShell 17.0 has
// for them. CodeTwin.Core is built against System.Text.Json 8.0.0.0 and System.Memory against Unsafe 4.0.4.1, so both are
// redirected to the packaged versions, and every dependency gets a code base so it resolves from the extension folder too.
// Keep the versions in line with the assemblies in the VSIX.
[assembly: ProvideBindingRedirection(
    AssemblyName = "System.Text.Json",
    PublicKeyToken = "cc7b13ffcd2ddd51",
    OldVersionLowerBound = "0.0.0.0",
    OldVersionUpperBound = "8.0.0.5",
    NewVersion = "8.0.0.5",
    CodeBase = "System.Text.Json.dll")]
[assembly: ProvideBindingRedirection(
    AssemblyName = "System.Runtime.CompilerServices.Unsafe",
    PublicKeyToken = "b03f5f7f11d50a3a",
    OldVersionLowerBound = "0.0.0.0",
    OldVersionUpperBound = "6.0.0.0",
    NewVersion = "6.0.0.0",
    CodeBase = "System.Runtime.CompilerServices.Unsafe.dll")]
[assembly: ProvideCodeBase(AssemblyName = "System.Text.Encodings.Web", PublicKeyToken = "cc7b13ffcd2ddd51", Version = "8.0.0.0", CodeBase = "System.Text.Encodings.Web.dll")]
[assembly: ProvideCodeBase(AssemblyName = "System.Threading.Tasks.Extensions", PublicKeyToken = "cc7b13ffcd2ddd51", Version = "4.2.0.1", CodeBase = "System.Threading.Tasks.Extensions.dll")]
[assembly: ProvideCodeBase(AssemblyName = "Microsoft.Bcl.AsyncInterfaces", PublicKeyToken = "cc7b13ffcd2ddd51", Version = "8.0.0.0", CodeBase = "Microsoft.Bcl.AsyncInterfaces.dll")]
[assembly: ProvideCodeBase(AssemblyName = "System.Memory", PublicKeyToken = "cc7b13ffcd2ddd51", Version = "4.0.1.2", CodeBase = "System.Memory.dll")]
[assembly: ProvideCodeBase(AssemblyName = "System.Buffers", PublicKeyToken = "cc7b13ffcd2ddd51", Version = "4.0.3.0", CodeBase = "System.Buffers.dll")]
[assembly: ProvideCodeBase(AssemblyName = "System.Numerics.Vectors", PublicKeyToken = "b03f5f7f11d50a3a", Version = "4.1.4.0", CodeBase = "System.Numerics.Vectors.dll")]
#endif
