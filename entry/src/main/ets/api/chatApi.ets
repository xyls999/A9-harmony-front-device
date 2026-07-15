import { ChatMessage, ChatRole } from './types';
import { Http } from './http';

let id = 100;
type Json = Record<string, Object>;
interface ChatRequest { content: string; }

export class ChatApi {
  static async sendStream(messages: ChatMessage[], onToken: (text: string) => void, onDone: (message: ChatMessage) => void): Promise<void> {
    const latest = messages.length > 0 ? messages[messages.length - 1].content : '';
    const body: ChatRequest = { content: latest };
    const raw = await Http.post('/api/chat/send', body);
    let reply = '网关未连接，无法确认设备状态或执行操作。';
    if (raw) {
      try {
        const value = JSON.parse(raw) as Json;
        if (typeof value.reply === 'string') reply = value.reply;
        else if (typeof value.content === 'string') reply = value.content;
        else if (typeof value.message === 'string') reply = value.message;
      } catch (_) {}
    }
    let index = 0;
    await new Promise<void>((resolve) => {
      const timer = setInterval(() => {
        index += 1;
        onToken(reply.slice(0, index));
        if (index >= reply.length) {
          clearInterval(timer);
          onDone({ id: `msg_${id++}`, role: ChatRole.ASSISTANT, content: reply, timestamp: Date.now() });
          resolve();
        }
      }, 24);
    });
  }

  static getWelcome(): string { return '你好，需要做什么？'; }
}
