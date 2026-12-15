/**
 * 蜂鸣提醒器：使用 AudioRenderer 合成两段短促 880Hz 提示音播放。
 * 音频渲染器懒创建并复用；任何初始化或播放失败都静默忽略，
 * 由调用方回退到震动提醒，保证应用不崩溃。
 */
import { audio } from '@kit.AudioKit';

export class Beeper {
  private static renderer: audio.AudioRenderer | null = null;
  private static creating: boolean = false;

  private static async ensureRenderer(): Promise<audio.AudioRenderer | null> {
    if (Beeper.renderer !== null) {
      return Beeper.renderer;
    }
    if (Beeper.creating) {
      return null;
    }
    Beeper.creating = true;
    try {
      const options: audio.AudioRendererOptions = {
        streamInfo: {
          samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_8000,
          channels: audio.AudioChannel.CHANNEL_1,
          sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE,
          encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW
        },
        rendererInfo: {
          usage: audio.StreamUsage.STREAM_USAGE_ALARM,
          rendererFlags: 0
        }
      };
      const renderer: audio.AudioRenderer = await audio.createAudioRenderer(options);
      await renderer.start();
      Beeper.renderer = renderer;
      return renderer;
    } catch (err) {
      return null;
    } finally {
      Beeper.creating = false;
    }
  }

  /** 合成两声短促提示音并写入播放，失败静默 */
  static async playBeep(): Promise<void> {
    const renderer: audio.AudioRenderer | null = await Beeper.ensureRenderer();
    if (renderer === null) {
      return;
    }
    try {
      const rate: number = 8000;
      const freq: number = 880;
      const toneMs: number = 140;
      const gapMs: number = 90;
      const toneN: number = Math.floor(rate * toneMs / 1000);
      const gapN: number = Math.floor(rate * gapMs / 1000);
      const sampleCount: number = toneN + gapN + toneN;
      const buf: ArrayBuffer = new ArrayBuffer(sampleCount * 2);
      const view: DataView = new DataView(buf);
      let idx: number = 0;
      const fill = (n: number, toneOn: boolean): void => {
        for (let i = 0; i < n; i++) {
          let v: number = 0;
          if (toneOn) {
            const t: number = i / rate;
            const fade: number = i < n * 0.15 ? i / (n * 0.15) : 1 - (i - n * 0.15) / (n * 0.85);
            v = Math.round(0.35 * 32767 * Math.sin(2 * Math.PI * freq * t) * fade);
          }
          view.setInt16(idx, v, true);
          idx += 2;
        }
      };
      fill(toneN, true);
      fill(gapN, false);
      fill(toneN, true);
      await renderer.write(buf);
    } catch (err) {
    }
  }
}
