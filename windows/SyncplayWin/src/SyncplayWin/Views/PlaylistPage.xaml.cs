using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Navigation;
using SyncplayWin.Core.ViewModels;
using SyncplayWin.Helpers;

namespace SyncplayWin.Views;

public sealed partial class PlaylistPage : Page
{
    public MainViewModel? ViewModel { get; private set; }

    public PlaylistPage()
    {
        InitializeComponent();
    }

    protected override void OnNavigatedTo(NavigationEventArgs e)
    {
        base.OnNavigatedTo(e);
        if (ViewModel is not null)
        {
            ViewModel.PropertyChanged -= PlaylistChanged;
        }

        ViewModel = e.Parameter as MainViewModel;
        if (ViewModel is not null)
        {
            ViewModel.PropertyChanged += PlaylistChanged;
            RefreshPlaylist();
        }
    }

    protected override void OnNavigatedFrom(NavigationEventArgs e)
    {
        base.OnNavigatedFrom(e);
        if (ViewModel is not null)
        {
            ViewModel.PropertyChanged -= PlaylistChanged;
        }
    }

    private void PlaylistChanged(object? sender, System.ComponentModel.PropertyChangedEventArgs e)
    {
        if (e.PropertyName is nameof(MainViewModel.CurrentPlaylistItem) or nameof(MainViewModel.PlaylistCount)) RefreshPlaylist();
    }

    private void RefreshPlaylist()
    {
        if (ViewModel is null) return;
        PlaylistListView.ItemsSource = ViewModel.Playlist.Select((name, index) =>
            new PlaylistRow(index, name, name == ViewModel.CurrentPlaylistItem)).ToList();
        var hasItems = ViewModel is { Playlist.Count: > 0 };
        EmptyStatePanel.Visibility = hasItems ? Visibility.Collapsed : Visibility.Visible;
        PlaylistListView.Visibility = hasItems ? Visibility.Visible : Visibility.Collapsed;
    }

    private async void AddToPlaylistButton_Click(object sender, RoutedEventArgs e)
    {
        if (ViewModel is null || App.CurrentApp.MainWindow is null)
        {
            return;
        }

        var path = await FilePickerHelper.PickFileAsync(App.CurrentApp.MainWindow);
        if (!string.IsNullOrWhiteSpace(path))
        {
            await ViewModel.AddToPlaylistCommand.ExecuteAsync(path);
        }
    }

    private static int GetIndex(object sender) =>
        sender is FrameworkElement { Tag: int index } ? index : -1;

    private async void PlayItemButton_Click(object sender, RoutedEventArgs e)
    {
        var idx = GetIndex(sender);
        if (idx >= 0 && ViewModel is not null)
        {
            await ViewModel.SelectPlaylistItemCommand.ExecuteAsync(idx);
        }
    }

    private async void ContextPlay_Click(object sender, RoutedEventArgs e)
    {
        var idx = GetIndex(sender);
        if (idx >= 0 && ViewModel is not null)
        {
            await ViewModel.SelectPlaylistItemCommand.ExecuteAsync(idx);
        }
    }

    private void Actions_Click(object sender, RoutedEventArgs e)
    {
        if (sender is Button { Parent: Grid row } button)
            row.ContextFlyout.ShowAt(button);
    }

    private async void ContextRemove_Click(object sender, RoutedEventArgs e)
    {
        var idx = GetIndex(sender);
        if (idx >= 0 && ViewModel is not null)
        {
            await ViewModel.RemoveFromPlaylistCommand.ExecuteAsync(idx);
        }
    }

    private async void ShuffleRemaining_Click(object sender, RoutedEventArgs e)
    {
        if (ViewModel is not null)
        {
            await ViewModel.ShuffleRemainingCommand.ExecuteAsync(null);
        }
    }

    private async void ShuffleEntire_Click(object sender, RoutedEventArgs e)
    {
        if (ViewModel is not null)
        {
            await ViewModel.ShuffleEntireCommand.ExecuteAsync(null);
        }
    }

    private async void UndoPlaylist_Click(object sender, RoutedEventArgs e)
    {
        if (ViewModel is not null)
        {
            await ViewModel.UndoPlaylistCommand.ExecuteAsync(null);
        }
    }
}

public sealed record PlaylistRow(int Index, string Name, bool Current)
{
    public string Glyph => Current ? "\uE768" : "\uE714";
    public string Description => Current ? "Current item" : "Media";
}
