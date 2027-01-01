using Eremi.Hosting;
using Eremi.StarterMinimal.Plugin.GUI.Presentation;

namespace Eremi.StarterMinimal.Plugin.GUI;

public sealed class Plugin : IEremiPlugin
{
    public void Register(FrontendOptions options)
    {
        options.AddLocalizationResources<Plugin>("Localization");
        PluginCatalog.Register(options);
    }
}
