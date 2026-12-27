type DetailExternalLinkProps = {
    url: string | null
}

function DetailExternalLink({
    url,
}: DetailExternalLinkProps) {
    if (!url?.trim()) {
        return <span>未登録</span>
    }

    let parsedUrl: URL

    try {
        parsedUrl = new URL(url)
    } catch {
        return <span className="break-all">{url}</span>
    }

    if (
        !['http:', 'https:'].includes(parsedUrl.protocol) ||
        parsedUrl.username ||
        parsedUrl.password
    ) {
        return <span className="break-all">{url}</span>
    }

    return (
        <a
            href={parsedUrl.href}
            target="_blank"
            rel="noopener noreferrer"
            className="break-all text-green-700 hover:underline"
        >
            {url}
        </a>
    )
}

export default DetailExternalLink