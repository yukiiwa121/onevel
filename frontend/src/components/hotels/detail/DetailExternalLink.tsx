import { getSafeExternalUrl } from '../../../utils/externalUrl'

type DetailExternalLinkProps = {
    url: string | null
}

function DetailExternalLink({
    url,
}: DetailExternalLinkProps) {
    if (!url?.trim()) {
        return <span>未登録</span>
    }

    const safeUrl = getSafeExternalUrl(url)

    if (!safeUrl) {
        return <span className="break-all">{url}</span>
    }

    return (
        <a
            href={safeUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="break-all text-green-700 hover:underline"
        >
            {url}
        </a>
    )
}

export default DetailExternalLink