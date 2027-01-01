import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { media } from '@kit.MediaKit';

export class SoundCueIds {
  static readonly START: string = 'start';
  static readonly STEP: string = 'step';
  static readonly FINISH: string = 'finish';
  static readonly STOP: string = 'stop';
  static readonly ALL: string[] = ['start', 'step', 'finish', 'stop'];
}

export interface SoundCueOption {
  cue: string;
  label: string;
}

export function soundCueOptions(): SoundCueOption[] {
  return [
    { cue: SoundCueIds.START, label: '开始' },
    { cue: SoundCueIds.STEP, label: '换一步' },
    { cue: SoundCueIds.FINISH, label: '完成' },
    { cue: SoundCueIds.STOP, label: '提前停下' }
  ];
}

export function soundCueLabel(cue: string): string {
  if (cue === SoundCueIds.START) {
    return '开始';
  }
  if (cue === SoundCueIds.STEP) {
    return '换一步';
  }
  if (cue === SoundCueIds.FINISH) {
    return '完成';
  }
  if (cue === SoundCueIds.STOP) {
    return '提前停下';
  }
  return '提示音';
}

function soundCueFile(cue: string): string {
  if (cue === SoundCueIds.START) {
    return 'kidsfit_start.wav';
  }
  if (cue === SoundCueIds.STEP) {
    return 'kidsfit_step.wav';
  }
  if (cue === SoundCueIds.FINISH) {
    return 'kidsfit_finish.wav';
  }
  if (cue === SoundCueIds.STOP) {
    return 'kidsfit_stop.wav';
  }
  return '';
}

/**
 * Plays one of four bundled, project-synthesized WAV cues from rawfile.
 *
 * The mapping matches the Flutter version:
 * start -> first start / new start, step -> continue or move one step,
 * finish -> completed, stop -> ended early.
 *
 * Sound is optional. A missing resource, codec problem, or device audio
 * failure returns false and never interrupts training. A play token stops
 * a superseded cue from leaking a second AVPlayer.
 */
export class SoundService {
  private player: media.AVPlayer | null = null;
  private available: boolean = true;
  private playToken: number = 0;

  isAvailable(): boolean {
    return this.available;
  }

  async playCue(context: common.UIAbilityContext, cue: string): Promise<boolean> {
    const fileName: string = soundCueFile(cue);
    if (fileName.length === 0) {
      return false;
    }
    this.playToken += 1;
    const token: number = this.playToken;
    await this.releaseCurrent();
    if (token !== this.playToken) {
      return false;
    }

    let created: media.AVPlayer | null = null;
    try {
      const nextPlayer: media.AVPlayer = await media.createAVPlayer();
      created = nextPlayer;
      if (token !== this.playToken) {
        await this.releasePlayer(nextPlayer);
        return false;
      }
      this.player = nextPlayer;
      nextPlayer.on('stateChange', (state: media.AVPlayerState) => {
        if (this.player !== nextPlayer) {
          return;
        }
        this.handleStateChange(nextPlayer, state);
      });
      nextPlayer.on('error', (error: BusinessError) => {
        if (this.player !== nextPlayer) {
          return;
        }
        this.available = false;
        this.releasePlayer(nextPlayer).catch(() => {
          // The error path may already have released this player.
        });
      });

      const rawFd = await context.resourceManager.getRawFd(fileName);
      if (token !== this.playToken || this.player !== nextPlayer) {
        await this.releasePlayer(nextPlayer);
        return false;
      }
      const descriptor: media.AVFileDescriptor = {
        fd: rawFd.fd,
        offset: rawFd.offset,
        length: rawFd.length
      };
      nextPlayer.fdSrc = descriptor;
      this.available = true;
      return true;
    } catch (error) {
      if (token === this.playToken) {
        this.available = false;
      }
      if (created !== null) {
        await this.releasePlayer(created);
      }
      return false;
    }
  }

  async dispose(): Promise<void> {
    this.playToken += 1;
    await this.releaseCurrent();
  }

  private async handleStateChange(player: media.AVPlayer, state: media.AVPlayerState): Promise<void> {
    if (this.player !== player) {
      return;
    }
    try {
      if (state === 'initialized') {
        await player.prepare();
      } else if (state === 'prepared') {
        if (this.player === player) {
          await player.play();
        }
      } else if (state === 'completed') {
        if (this.player === player) {
          await this.releasePlayer(player);
        }
      }
    } catch (error) {
      if (this.player === player) {
        this.available = false;
      }
      await this.releasePlayer(player);
    }
  }

  private async releaseCurrent(): Promise<void> {
    const current: media.AVPlayer | null = this.player;
    if (current !== null) {
      await this.releasePlayer(current);
    }
  }

  private async releasePlayer(player: media.AVPlayer): Promise<void> {
    if (this.player === player) {
      this.player = null;
    }
    try {
      await player.release();
    } catch (error) {
      // The player may already be released after an error event.
    }
  }
}

export const soundService: SoundService = new SoundService();
