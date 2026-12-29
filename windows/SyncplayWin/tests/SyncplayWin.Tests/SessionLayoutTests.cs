using SyncplayWin.Core.Models;
using SyncplayWin.Core.Services;
using SyncplayWin.Core.ViewModels;
using Xunit;

namespace SyncplayWin.Tests;

public class SessionLayoutTests
{
    [Fact]
    public void PlaybackTracksThePlayerOnlyWhileConnected()
    {
        using var bridge = new SyncplayBridgeService();
        var model = new MainViewModel(bridge);
        var playing = Assert.IsType<PlaybackStateBridgeEvent>(BridgeEventParser.ParseLine(
            """{"type":"playback_state","payload":{"paused":false}}"""));
        model.ApplyEvent(playing);
        Assert.True(model.IsPaused);
        model.ApplyEvent(new ConnectionStateBridgeEvent(true, "Connected"));
        model.ApplyEvent(playing);
        Assert.False(model.IsPaused);
        model.ApplyEvent(new ConnectionStateBridgeEvent(false, "Offline"));
        Assert.True(model.IsPaused);
    }

    [Fact]
    public void ChatPreservesTheMessageAndUsesOneTextElementForTheAvatar()
    {
        var item = new SyncplayMessageItem { Text = "<🎬 Alex> a > b" };
        Assert.True(item.IsChat);
        Assert.Equal("🎬 Alex", item.Author);
        Assert.Equal("🎬", item.Initial);
        Assert.Equal("a > b", item.Body);
        Assert.True((item with { IsMotd = true }).IsActivity);
        Assert.True((item with { IsError = true }).IsActivity);
        Assert.True((item with { Text = "Alex joined" }).IsActivity);
    }
}
