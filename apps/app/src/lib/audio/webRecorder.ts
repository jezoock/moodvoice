/**
 * Lightweight Web Audio API microphone recorder used on platforms where native cpal
 * capture is unavailable (browser preview / WebView mobile fallback).
 * Captures mono PCM directly in RAM without writing files to disk.
 */
export interface WebCaptureResult {
  samples: number[];
  sampleRate: number;
  durationMs: number;
}

export class WebAudioMicRecorder {
  private stream: MediaStream | null = null;
  private ctx: AudioContext | null = null;
  private source: MediaStreamAudioSourceNode | null = null;
  private processor: ScriptProcessorNode | null = null;
  private chunks: Float32Array[] = [];
  private startedAt = 0;
  private latestAmplitude = 0;
  private quietTicks = 0;

  async start(): Promise<void> {
    if (!navigator.mediaDevices?.getUserMedia) {
      throw new Error('microphone_unavailable');
    }
    this.stream = await navigator.mediaDevices.getUserMedia({
      audio: {
        channelCount: 1,
        echoCancellation: true,
        noiseSuppression: true,
      },
    });
    const AudioCtx = window.AudioContext;
    this.ctx = new AudioCtx();
    this.source = this.ctx.createMediaStreamSource(this.stream);
    this.processor = this.ctx.createScriptProcessor(2048, 1, 1);
    this.chunks = [];
    this.startedAt = Date.now();
    this.latestAmplitude = 0;
    this.quietTicks = 0;

    this.processor.onaudioprocess = event => {
      const input = event.inputBuffer.getChannelData(0);
      const copy = new Float32Array(input.length);
      copy.set(input);
      this.chunks.push(copy);

      let sumSq = 0;
      for (let i = 0; i < input.length; i += 1) {
        sumSq += input[i] * input[i];
      }
      const rms = Math.sqrt(sumSq / Math.max(1, input.length));
      this.latestAmplitude = Math.min(1, Math.max(0, rms * 3.2));
      if (this.latestAmplitude < 0.06) {
        this.quietTicks += 1;
      } else {
        this.quietTicks = 0;
      }
    };

    this.source.connect(this.processor);
    this.processor.connect(this.ctx.destination);
  }

  getStatus(): { amplitude: number; durationMs: number; silenceDetected: boolean } {
    return {
      amplitude: this.latestAmplitude,
      durationMs: Math.max(0, Date.now() - this.startedAt),
      silenceDetected: this.quietTicks >= 20,
    };
  }

  async stop(): Promise<WebCaptureResult> {
    const sampleRate = this.ctx?.sampleRate ?? 16_000;
    const durationMs = Math.max(400, Date.now() - this.startedAt);
    const totalLen = this.chunks.reduce((acc, c) => acc + c.length, 0);
    const merged = new Array<number>(totalLen);
    let offset = 0;
    for (const chunk of this.chunks) {
      for (let i = 0; i < chunk.length; i += 1) {
        merged[offset + i] = chunk[i];
      }
      offset += chunk.length;
    }
    await this.cleanup();
    return { samples: merged, sampleRate, durationMs };
  }

  async cancel(): Promise<void> {
    await this.cleanup();
  }

  private async cleanup(): Promise<void> {
    this.processor?.disconnect();
    this.source?.disconnect();
    for (const track of this.stream?.getTracks() ?? []) {
      track.stop();
    }
    if (this.ctx && this.ctx.state !== 'closed') {
      await this.ctx.close();
    }
    for (const chunk of this.chunks) {
      chunk.fill(0);
    }
    this.chunks = [];
    this.processor = null;
    this.source = null;
    this.stream = null;
    this.ctx = null;
  }
}
