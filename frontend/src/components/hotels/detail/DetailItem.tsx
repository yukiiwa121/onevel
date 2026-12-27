type DetailItemProps = {
    label: string
    value: string | number | null
}

function DetailItem({
    label,
    value,
}: DetailItemProps) {
    const hasValue =
        value !== null &&
        String(value).trim() !== ''

    return (
        <div className="border-b border-gray-100 py-3">
            <dt className="mb-1 text-sm font-medium text-gray-500">
                {label}
            </dt>

            <dd className="whitespace-pre-wrap break-words
                           text-sm text-gray-900">
                {hasValue ? value : '未登録'}
            </dd>
        </div>
    )
}

export default DetailItem