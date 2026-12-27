type AcceptanceStatusProps = {
    accepted: boolean
}

function AcceptanceStatus({
    accepted,
}: AcceptanceStatusProps) {
    return (
        <span
            className={`text-sm font-medium ${
                accepted
                    ? 'text-green-700'
                    : 'text-red-600'
            }`}
        >
            {accepted ? '受け入れ可' : '受け入れ不可'}
        </span>
    )
}

export default AcceptanceStatus