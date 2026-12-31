using System.Collections.Specialized;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Navigation;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Hosting;
using Windows.UI.ViewManagement;
using SyncplayWin.Core.ViewModels;
using Windows.System;

namespace SyncplayWin.Views;

public sealed partial class ChatPage : Page
{
    public MainViewModel? ViewModel { get; private set; }

    public ChatPage()
    {
        InitializeComponent();
        // Avoid replaying list-wide entrance and reposition transitions.
        MessagesListView.ItemContainerTransitions = new Microsoft.UI.Xaml.Media.Animation.TransitionCollection();
    }

    protected override void OnNavigatedTo(NavigationEventArgs e)
    {
        base.OnNavigatedTo(e);
        _active = true;
        if (ViewModel is not null)
        {
            ViewModel.PropertyChanged -= SessionChanged;
            ViewModel.Messages.CollectionChanged -= Messages_CollectionChanged;
        }

        ViewModel = e.Parameter as MainViewModel;
        if (ViewModel is not null)
        {
            MessagesListView.ItemsSource = ViewModel.Messages;
            ViewModel.Messages.CollectionChanged += Messages_CollectionChanged;
            ViewModel.PropertyChanged += SessionChanged;
            ChatInputBox.Text = ViewModel.ChatInput;
            UpdateComposer();
            UpdateEmptyState();
            if (ViewModel.Messages.Count > 0) MessagesListView.ScrollIntoView(ViewModel.Messages[^1]);
        }
    }

    protected override void OnNavigatedFrom(NavigationEventArgs e)
    {
        base.OnNavigatedFrom(e);
        _active = false;
        if (ViewModel is not null)
        {
            ViewModel.PropertyChanged -= SessionChanged;
            ViewModel.Messages.CollectionChanged -= Messages_CollectionChanged;
        }
    }

    private readonly UISettings _settings = new();
    private bool _active;
    private bool _followQueued;

    private void Messages_CollectionChanged(object? sender, NotifyCollectionChangedEventArgs e)
    {
        if (e.Action == NotifyCollectionChangedAction.Reset || ViewModel?.Messages.Count <= 1)
            UpdateEmptyState();

        if (_followQueued || e.Action != NotifyCollectionChangedAction.Add ||
            ViewModel is null || e.NewStartingIndex + e.NewItems!.Count != ViewModel.Messages.Count)
            return;

        // Measure before layout expands the extent. Leave history readers in place.
        var viewer = FindScroller(MessagesListView);
        if (viewer != null && viewer.ScrollableHeight - viewer.VerticalOffset > 32)
            return;

        // A burst of room events needs just one scroll and one entrance.
        _followQueued = DispatcherQueue.TryEnqueue(FollowLatest);
    }

    private static ScrollViewer? FindScroller(DependencyObject parent)
    {
        if (parent is ScrollViewer viewer) return viewer;
        for (var i = 0; i < VisualTreeHelper.GetChildrenCount(parent); i++)
        {
            var child = FindScroller(VisualTreeHelper.GetChild(parent, i));
            if (child != null) return child;
        }
        return null;
    }

    private void FollowLatest()
    {
        _followQueued = false;
        if (!_active || ViewModel is not { Messages.Count: > 0 }) return;

        var index = ViewModel.Messages.Count - 1;
        // Commit the new extent before targeting a virtualized row.
        MessagesListView.UpdateLayout();
        MessagesListView.ScrollIntoView(ViewModel.Messages[index]);
        if (!_settings.AnimationsEnabled) return;

        MessagesListView.UpdateLayout();
        if (MessagesListView.ContainerFromIndex(index) is not ListViewItem row) return;
        var visual = ElementCompositionPreview.GetElementVisual(row);
        var fade = visual.Compositor.CreateScalarKeyFrameAnimation();
        fade.InsertKeyFrame(0, 0.35f);
        fade.InsertKeyFrame(1, 1f);
        fade.Duration = TimeSpan.FromMilliseconds(150);
        visual.StartAnimation("Opacity", fade);
    }

    private void UpdateEmptyState()
    {
        var hasMessages = ViewModel is { Messages.Count: > 0 };
        EmptyStatePanel.Visibility = hasMessages ? Visibility.Collapsed : Visibility.Visible;
        MessagesListView.Visibility = hasMessages ? Visibility.Visible : Visibility.Collapsed;
    }

    private void ChatInputBox_TextChanged(object sender, TextChangedEventArgs e)
    {
        if (ViewModel is not null) ViewModel.ChatInput = ChatInputBox.Text;
        UpdateComposer();
    }

    private void SessionChanged(object? sender, System.ComponentModel.PropertyChangedEventArgs e)
    {
        if (e.PropertyName is nameof(MainViewModel.RoomName) or nameof(MainViewModel.IsConnected))
            UpdateComposer();
    }

    private void UpdateComposer()
    {
        if (ViewModel is null) return;
        ChatInputBox.PlaceholderText = $"Message {ViewModel.RoomName}";
        SendButton.IsEnabled = ViewModel.IsConnected && !string.IsNullOrWhiteSpace(ChatInputBox.Text);
    }

    private async void ChatInputBox_KeyDown(object sender, KeyRoutedEventArgs e)
    {
        if (e.Key == VirtualKey.Enter)
        {
            e.Handled = true;
            await SendCurrentChatAsync();
        }
    }

    private async void SendButton_Click(object sender, RoutedEventArgs e)
    {
        await SendCurrentChatAsync();
    }

    private async Task SendCurrentChatAsync()
    {
        if (ViewModel is not { IsConnected: true } || string.IsNullOrWhiteSpace(ChatInputBox.Text))
        {
            return;
        }

        var sending = ViewModel.SendChatCommand.ExecuteAsync(null);
        ChatInputBox.Text = string.Empty;
        ChatInputBox.Focus(FocusState.Programmatic);
        await sending;
    }
}
