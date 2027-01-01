using Eremi.Hosting;
using Eremi.StarterMinimal.Plugin.DTO.Contract;
using Eremi.StarterMinimal.Plugin.GUI.Presentation.Tools;

namespace Eremi.StarterMinimal.Plugin.GUI.Presentation;

public static class PluginCatalog
{
    private const string ToolIconSource = "plugin";

    public static void Register(FrontendOptions options)
    {
        // One placeholder sidebar tool — the clean starting point for your first feature.
        options.AddToolView<HelloView>(
            StarterMinimalContract.PluginId + "-hello",
            "Hello",
            ToolIconSource,
            order: 10,
            titleResourceKey: "PluginStarterMinimal_Tool_Hello_Title");
    }
}
