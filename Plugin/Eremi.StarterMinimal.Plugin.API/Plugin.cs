using Eremi.Backend.Configuration;
using Eremi.Backend.Plugins;

namespace Eremi.StarterMinimal.Plugin.API;

/// <summary>
/// Backend entry point for the minimal starter plugin. It ships no backend surface yet — a clean canvas.
/// </summary>
public sealed class Plugin : IEremiBackendPlugin
{
    public void Register(BackendOptions options)
    {
        // No backend surface yet — register permissions, a DbContext (AddWorkspacePluginDbContext<T>) and operation handlers here as you add features.
    }
}
