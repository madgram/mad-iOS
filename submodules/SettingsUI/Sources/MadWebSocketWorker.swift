import Foundation
import UIKit
import Display
import AccountContext
import TelegramPresentationData
import TelegramUIPreferences
import PromptUI
import UndoUI

enum MadWebSocketWorker {
    static let guideUrl = "https://github.com/Flowseal/tg-ws-proxy/blob/main/docs/RU/CfWorker.md"
    static let domainGuideUrl = "https://github.com/Flowseal/tg-ws-proxy/blob/main/docs/RU/CfProxy.md"

    static let code = """
import { connect } from "cloudflare:sockets";

function toBytes(data) {
	if (data instanceof ArrayBuffer) {
		return new Uint8Array(data);
	}
	if (typeof data === "string") {
		return new TextEncoder().encode(data);
	}
	if (data && typeof data.arrayBuffer === "function") {
		return data.arrayBuffer().then((ab) => new Uint8Array(ab));
	}
	return new Uint8Array();
}

const TELEGRAM_NETWORKS = [
	["149.154.160.0", 20],
	["91.108.4.0", 22],
	["91.108.8.0", 22],
	["91.108.12.0", 22],
	["91.108.16.0", 22],
	["91.108.20.0", 22],
	["91.108.56.0", 22],
	["91.105.192.0", 23],
	["95.161.64.0", 20],
	["185.76.151.0", 24],
];

function ipv4ToNumber(value) {
	const parts = (value || "").split(".");
	if (parts.length !== 4) {
		return null;
	}
	let result = 0;
	for (const part of parts) {
		if (!/^[0-9]{1,3}$/.test(part)) {
			return null;
		}
		const octet = Number(part);
		if (octet > 255) {
			return null;
		}
		result = result * 256 + octet;
	}
	return result;
}

function isTelegramAddress(value) {
	const address = ipv4ToNumber(value);
	if (address === null) {
		return false;
	}
	return TELEGRAM_NETWORKS.some(([base, bits]) => {
		const size = 2 ** (32 - bits);
		const start = ipv4ToNumber(base);
		return address >= start && address < start + size;
	});
}

export default {
	async fetch(request) {
		if ((request.headers.get("Upgrade") || "").toLowerCase() !== "websocket") {
			return new Response("Expected websocket", { status: 426 });
		}

		const url = new URL(request.url);
		if (url.pathname !== "/apiws") {
			return new Response("Not found", { status: 404 });
		}

		const dst = url.searchParams.get("dst");
		if (!isTelegramAddress(dst)) {
			return new Response("Forbidden", { status: 403 });
		}
		const pair = new WebSocketPair();
		const client = pair[0];
		const server = pair[1];
		server.accept();

		const socket = connect({ hostname: dst, port: 443 });
		const tcpReader = socket.readable.getReader();
		const tcpWriter = socket.writable.getWriter();

		server.addEventListener("message", async (event) => {
			try {
				await tcpWriter.write(await toBytes(event.data));
			} catch {
				try {
					server.close(1011, "tcp write failed");
				} catch {}
			}
		});

		server.addEventListener("close", async () => {
			try {
				await tcpWriter.close();
			} catch {}
			try {
				socket.close();
			} catch {}
		});

		(async () => {
			try {
				while (true) {
					const { value, done } = await tcpReader.read();
					if (done) {
						break;
					}
					if (value) {
						server.send(value);
					}
				}
			} catch {
			} finally {
				try {
					server.close();
				} catch {}
				try {
					tcpReader.releaseLock();
				} catch {}
				try {
					socket.close();
				} catch {}
			}
		})();

		return new Response(null, { status: 101, webSocket: client });
	},
};
"""

    static func present(context: AccountContext, present: @escaping (ViewController) -> Void) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let strings = presentationData.strings.localFeatures.more
        let sheet = ActionSheetController(presentationData: presentationData)
        sheet.setItemGroups([
            ActionSheetItemGroup(items: [
                ActionSheetTextItem(title: strings.webSocketWorkerSheet),
                ActionSheetButtonItem(title: strings.webSocketWorkerSetDomain, color: .accent, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                    let current = InterfaceTuningSettingsStore.shared.cached.webSocketWorkerDomains
                    let prompt = promptController(context: context, text: strings.webSocketWorkerSetDomain, subtitle: strings.webSocketWorkerDomainHint, value: current, placeholder: "name.username.workers.dev", characterLimit: 1000, apply: { value in
                        guard let value else {
                            return
                        }
                        InterfaceTuningSettingsStore.shared.update { settings in
                            var settings = settings
                            settings.webSocketWorkerDomains = value.trimmingCharacters(in: .whitespacesAndNewlines)
                            return settings
                        }
                    })
                    present(prompt)
                }),
                ActionSheetButtonItem(title: strings.webSocketWorkerCopyCode, color: .accent, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                    UIPasteboard.general.string = MadWebSocketWorker.code
                    present(UndoOverlayController(presentationData: presentationData, content: .info(title: nil, text: strings.webSocketWorkerCopied, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }))
                }),
                ActionSheetButtonItem(title: strings.webSocketWorkerGuide, color: .accent, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                    context.sharedContext.applicationBindings.openUrl(MadWebSocketWorker.guideUrl)
                }),
                ActionSheetButtonItem(title: strings.webSocketOwnDomain, color: .accent, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                    let current = InterfaceTuningSettingsStore.shared.cached.webSocketCloudflareDomains
                    let prompt = promptController(context: context, text: strings.webSocketOwnDomain, subtitle: strings.webSocketOwnDomainHint, value: current, placeholder: "example.com", characterLimit: 1000, apply: { value in
                        guard let value else {
                            return
                        }
                        InterfaceTuningSettingsStore.shared.update { settings in
                            var settings = settings
                            settings.webSocketCloudflareDomains = value.trimmingCharacters(in: .whitespacesAndNewlines)
                            return settings
                        }
                    })
                    present(prompt)
                }),
                ActionSheetButtonItem(title: strings.webSocketOwnDomainGuide, color: .accent, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                    context.sharedContext.applicationBindings.openUrl(MadWebSocketWorker.domainGuideUrl)
                })
            ]),
            ActionSheetItemGroup(items: [
                ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                })
            ])
        ])
        present(sheet)
    }
}
