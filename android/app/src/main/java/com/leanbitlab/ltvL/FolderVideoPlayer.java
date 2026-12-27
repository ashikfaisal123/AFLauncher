package com.omeda.arc;

import android.content.Context;
import android.net.Uri;
import android.os.Build;
import androidx.media3.common.C;
import androidx.media3.common.MediaItem;
import androidx.media3.common.PlaybackException;
import androidx.media3.common.Player;
import androidx.media3.common.VideoSize;
import androidx.media3.common.util.UnstableApi;
import androidx.media3.exoplayer.DefaultRenderersFactory;
import androidx.media3.exoplayer.ExoPlayer;
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.view.TextureRegistry;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.Map;

/** Muted playback of files from a user-selected wallpaper folder. */
@UnstableApi
final class FolderVideoPlayer {
    private final Context context;
    private final TextureRegistry textures;
    private ExoPlayer player;
    private TextureRegistry.SurfaceProducer surface;
    private MethodChannel.Result pending;
    private MethodChannel.Result completion;
    private boolean ended;

    FolderVideoPlayer(Context context, TextureRegistry textures) {
        this.context = context;
        this.textures = textures;
    }

    void play(String source, int plays, MethodChannel.Result result) {
        close();
        Uri uri = Uri.parse(source);
        boolean bundledFile = "file".equals(uri.getScheme()) && uri.getPath() != null
                && new java.io.File(uri.getPath()).toPath().normalize().startsWith(
                        new java.io.File(context.getFilesDir(), "arc-public-media").toPath());
        if (!"content".equals(uri.getScheme()) && !bundledFile) {
            result.error("bad_video_uri", "Expected a selected or bundled video", null);
            return;
        }
        pending = result;
        try {
            var renderers = new DefaultRenderersFactory(context).setEnableDecoderFallback(true);
            if ("pc_x86_64".equals(Build.DEVICE)) {
                renderers.setMediaCodecSelector((mime, secure, tunneled) -> {
                    var codecs = new ArrayList<>(
                            MediaCodecSelector.DEFAULT.getDecoderInfos(mime, secure, tunneled));
                    // The PC vendor decoder has aborted during wallpaper rotation.
                    codecs.sort(Comparator.comparing(codec -> !codec.softwareOnly));
                    return codecs;
                });
            }
            surface = textures.createSurfaceProducer();
            player = new ExoPlayer.Builder(context, renderers).build();
            surface.setCallback(new TextureRegistry.SurfaceProducer.Callback() {
                @Override public void onSurfaceAvailable() {
                    if (player != null && surface != null) player.setVideoSurface(surface.getSurface());
                }

                @Override public void onSurfaceCleanup() {
                    if (player != null) player.setVideoSurface(null);
                }
            });
            player.setVideoSurface(surface.getSurface());
            player.setVolume(0);
            player.setRepeatMode(plays == 1 ? Player.REPEAT_MODE_OFF : Player.REPEAT_MODE_ONE);
            player.setTrackSelectionParameters(player.getTrackSelectionParameters()
                    .buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_AUDIO, true).build());
            player.addListener(new Player.Listener() {
                private int completedPlays;

                @Override public void onMediaItemTransition(MediaItem item, int reason) {
                    if (plays > 1 && reason == Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT
                            && ++completedPlays == plays - 1) {
                        player.setRepeatMode(Player.REPEAT_MODE_OFF);
                    }
                }

                @Override public void onPlaybackStateChanged(int state) {
                    if (plays <= 0 || state != Player.STATE_ENDED) return;
                    ended = true;
                    finishCompletion(true);
                }

                @Override public void onVideoSizeChanged(VideoSize size) {
                    if (pending == null || size.width <= 0 || size.height <= 0) return;
                    var ready = pending;
                    pending = null;
                    ready.success(Map.of("texture", surface.id(),
                            "width", size.width, "height", size.height));
                }

                @Override public void onPlayerError(PlaybackException failure) {
                    fail(failure.getErrorCodeName());
                }
            });
            player.setMediaItem(MediaItem.fromUri(uri));
            player.prepare();
            player.play();
        } catch (RuntimeException failure) {
            fail("Could not open the video");
        }
    }

    void waitForEnd(long textureId, MethodChannel.Result result) {
        if (surface == null || surface.id() != textureId || completion != null) {
            result.success(false);
        } else if (ended) {
            result.success(true);
        } else {
            completion = result;
        }
    }

    private void finishCompletion(boolean finished) {
        if (completion == null) return;
        var result = completion;
        completion = null;
        result.success(finished);
    }

    private void fail(String message) {
        if (pending != null) pending.error("folder_video_playback", message, null);
        pending = null;
        close();
    }

    void close() {
        finishCompletion(false);
        ended = false;
        if (pending != null) pending.error("folder_video_cancelled", "Video closed", null);
        pending = null;
        if (player != null) player.release();
        player = null;
        if (surface != null) surface.release();
        surface = null;
    }
}
