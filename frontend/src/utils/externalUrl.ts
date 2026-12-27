// 安全な外部リンクURLを取得
export function getSafeExternalUrl(
    url: string | null,
): string | null {
    if (!url?.trim()) {
        return null
    }

    try {
        const parsedUrl = new URL(url)

        if (
            !['http:', 'https:'].includes(parsedUrl.protocol) ||
            parsedUrl.username ||
            parsedUrl.password
        ) {
            return null
        }

        return parsedUrl.href
    } catch {
        return null
    }
}