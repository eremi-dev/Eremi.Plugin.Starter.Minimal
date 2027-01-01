# The UI never blocks

The GUI half runs on the UI thread of the client. In the browser (WebAssembly) there is **only one thread**: anything
that waits synchronously freezes the whole page, and waiting on a network call can deadlock it for good. On the desktop a
blocked UI thread shows as a frozen window. So all waiting in the GUI is asynchronous, and data is loaded lazily.

## Hard rules

- **Never** `.Result`, `.Wait()`, `.GetAwaiter().GetResult()`, `Thread.Sleep` or a busy loop in GUI code.
- Every operation call is awaited: `await client.InvokeAsync<…>(…)`. Pass a `CancellationToken`.
- No `Task.Run` around I/O — it is already asynchronous. CPU-heavy work belongs in the API half anyway; if something
  truly must compute on the client, run it with `Task.Run` and come back with `await` (never touch controls from it).
- `async void` only for event handlers, and each such handler catches its exceptions (see below).
- Do not use `ConfigureAwait(false)` in GUI code before touching controls; the code after `await` must stay on the UI
  thread.
- Timers and animations: no fast `DispatcherTimer` loops for movement; use the theme's transitions and the control
  library's animation helpers.

## Lazy loading

- **Constructor:** build the UI only (load XAML, find controls, wire events). No data loading.
- **First show:** start loading when the view is attached for the first time; remember that it ran, so moving the view to
  another dock or tab does not load again.
- **Sections and tabs** load their data when they are first opened, not all at once with the parent.
- **Large lists:** the server half filters and searches; the view keeps the result in `ItemsSource` and virtualizes it.
  Never load "everything" to filter on the client, never cut a list off at an arbitrary count in the view.
- **Search boxes** wait briefly after the last key press (about 300 ms) and cancel the previous search.
- While loading, show a `Preloader` (or the control's busy state) in the area that is loading — the rest of the view stays
  usable.

## Pattern

```csharp
public partial class VisitsView : EremiPluginView
{
    private CancellationTokenSource? _load;
    private bool _loaded;

    protected override async void OnAttachedToVisualTree(VisualTreeAttachmentEventArgs e)
    {
        base.OnAttachedToVisualTree(e);
        if (_loaded)
        {
            return;
        }

        _loaded = true;
        await LoadAsync();
    }

    protected override void OnDetachedFromVisualTree(VisualTreeAttachmentEventArgs e)
    {
        base.OnDetachedFromVisualTree(e);
        // Moving the view keeps its data; only cancel what is still running.
        _load?.Cancel();
    }

    private async Task LoadAsync()
    {
        _load?.Cancel();
        _load = new CancellationTokenSource();
        var token = _load.Token;
        Busy.IsVisible = true;
        try
        {
            var result = await _backend.ListVisitsAsync(token);
            Visits.ItemsSource = result.Items;
        }
        catch (OperationCanceledException) when (token.IsCancellationRequested)
        {
            // The view was moved or reloaded; the next load takes over.
            _loaded = false;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Loading visits failed");
            // One sentence in the view (an inline message or the form's ValidationSummary), never a stack trace.
            ShowMessage(L("PluginVisitPlanner_Visits_LoadFailed", "The visits could not be loaded."));
        }
        finally
        {
            Busy.IsVisible = false;
        }
    }
}
```

Adapt names to the view; keep the shape: load once, cancel on detach, show progress, catch and report.

## Errors

- Expected failures (no permission, record changed by someone else, validation) come back from the API as clear
  messages; show them in the form (`ValidationSummary`) or with the host's conflict dialog
  (`ShowRecordConflictAsync`).
- Unexpected exceptions in an event handler are logged with `ILogger` (injected or `Resolve<ILogger<T>>()`) and turned
  into one sentence for the user. Never swallow them silently, never show a stack trace as the only message.

## API half

- Handlers are `async` all the way down, take the `CancellationToken` and pass it to EF Core (`ToListAsync(token)`,
  `SaveChangesAsync(token)`) and to outgoing HTTP.
- Return small pages of data with a total count when lists can grow; the GUI asks for the next page when the user scrolls
  or searches.
- Long-running work (imports, reports over thousands of rows) runs as scheduled/background work in the API, not inside a
  request the user waits on.
