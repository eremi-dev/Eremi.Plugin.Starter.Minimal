using Avalonia.Controls;
using Avalonia.Markup.Xaml;
using Eremi.Hosting;

namespace Eremi.StarterMinimal.Plugin.GUI.Presentation.Tools;

public partial class HelloView : EremiPluginView
{
    private readonly TextBlock _titleText = null!;
    private readonly TextBlock _bodyText = null!;

    public HelloView()
    {
        AvaloniaXamlLoader.Load(this);
        _titleText = this.FindControl<TextBlock>("TitleText")!;
        _bodyText = this.FindControl<TextBlock>("BodyText")!;
        OnApplyText();
    }

    protected override void OnApplyText()
    {
        _titleText.Text = L("PluginStarterMinimal_Tool_Hello_Title", "Hello 👋");
        _bodyText.Text = L(
            "PluginStarterMinimal_Tool_Hello_Body",
            "Your plugin is loaded and registered. Start building here.");
    }
}
