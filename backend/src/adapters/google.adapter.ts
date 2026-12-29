import { google } from 'googleapis';
import { IndexingAdapter, AdapterType, AdapterTier, AdapterResult, SubmissionContext } from './adapter.interface';

export class GoogleAdapter implements IndexingAdapter {
  readonly name = 'Google Indexing API';
  readonly type: AdapterType = 'api';
  readonly tier: AdapterTier = 'primary';
  
  private jwtClient: any;
  private indexing: any;
  private configured: boolean = false;

  constructor() {
    this.init();
  }

  private init() {
    // Credentials come from the environment only — never a committed file.
    // Set GOOGLE_SERVICE_ACCOUNT_JSON to the full service-account JSON.
    const raw = process.env.GOOGLE_SERVICE_ACCOUNT_JSON?.trim();
    if (!raw) {
      console.log('[GoogleAdapter] GOOGLE_SERVICE_ACCOUNT_JSON not set — adapter disabled');
      return;
    }
    try {
      const credentials = JSON.parse(raw);
      this.jwtClient = new google.auth.JWT({
        email: credentials.client_email,
        key: credentials.private_key,
        scopes: ['https://www.googleapis.com/auth/indexing'],
      });
      this.indexing = google.indexing({ version: 'v3', auth: this.jwtClient });
      this.configured = true;
      console.log(`[GoogleAdapter] Configured with service account: ${credentials.client_email}`);
    } catch (err) {
      console.error('[GoogleAdapter] Failed to parse GOOGLE_SERVICE_ACCOUNT_JSON:', err);
    }
  }

  isConfigured(): boolean {
    return this.configured;
  }

  async submit(url: string, _context?: SubmissionContext): Promise<AdapterResult> {
    if (!this.isConfigured()) {
      throw new Error('GoogleAdapter is not configured. Missing GOOGLE_SERVICE_ACCOUNT_JSON');
    }

    try {
      const response = await this.indexing.urlNotifications.publish({
        requestBody: { url, type: 'URL_UPDATED' },
      });
      return {
        adapter: this.name,
        success: true,
        tier: this.tier,
        detail: `Submitted to Google (Status: ${response.status})`,
      };
    } catch (error: any) {
      const status = error?.code || error?.response?.status;
      const message = error.message || error.toString();
      // Provide actionable error messages
      if (status === 403) {
        throw new Error(
          `Google Indexing API 403: Service account lacks permission. ` +
          `Ensure the service account is added as an Owner in Google Search Console for the target site. ` +
          `Note: This API only works for JobPosting and BroadcastEvent pages. Original: ${message}`
        );
      }
      throw new Error(`Google Indexing API failed (${status || 'unknown'}): ${message}`);
    }
  }
}

