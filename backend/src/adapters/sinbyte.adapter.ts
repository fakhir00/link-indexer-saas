import { IndexingAdapter, AdapterType, AdapterTier, AdapterResult, SubmissionContext } from './adapter.interface';

/**
 * Sinbyte (app.sinbyte.com) — paid backlink/URL indexing service.
 * Unlike Google's Indexing API it accepts arbitrary public URLs without
 * Search Console ownership; it charges credits per submitted link
 * (Fast mode = 3 credits/link, re-submits misses, reports ~day 2/4).
 * Set SINBYTE_API_KEY in the environment. Optional: SINBYTE_DRIPFEED_DAYS.
 */
export class SinbyteAdapter implements IndexingAdapter {
  readonly name = 'Sinbyte';
  readonly type: AdapterType = 'api';
  readonly tier: AdapterTier = 'primary';
  private apiKey: string | undefined;
  private dripfeedDays: number;
  private timeoutMs: number;

  constructor() {
    this.apiKey = process.env.SINBYTE_API_KEY?.trim() || undefined;
    this.dripfeedDays = Number(process.env.SINBYTE_DRIPFEED_DAYS ?? 1);
    this.timeoutMs = Number(process.env.INDEXING_REQUEST_TIMEOUT_MS ?? 15000);
  }

  isConfigured(): boolean {
    return !!this.apiKey;
  }

  async submit(url: string, context?: SubmissionContext): Promise<AdapterResult> {
    if (!this.apiKey) throw new Error('Sinbyte is not configured. Missing SINBYTE_API_KEY.');

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), this.timeoutMs);
    try {
      const res = await fetch('https://app.sinbyte.com/api/indexing/', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          apikey: this.apiKey,
          name: context?.campaignName ?? 'IndexFlow',
          dripfeed: this.dripfeedDays,
          links: [url],
        }),
        signal: controller.signal,
      });
      const text = await res.text().catch(() => '');
      let data: any = null;
      try { data = JSON.parse(text); } catch { /* non-JSON response */ }

      const ok = res.ok && (data?.success === true || data?.status === 'success' || data?.error === undefined);
      if (!ok) {
        throw new Error(`Sinbyte ${res.status}: ${(data?.message ?? data?.error ?? text ?? res.statusText).toString().slice(0, 300)}`);
      }
      return {
        adapter: this.name,
        success: true,
        tier: this.tier,
        detail: `Submitted to Sinbyte (task ${data?.task_id ?? data?.id ?? 'created'}, dripfeed ${this.dripfeedDays}d)`,
      };
    } finally {
      clearTimeout(timeout);
    }
  }
}
