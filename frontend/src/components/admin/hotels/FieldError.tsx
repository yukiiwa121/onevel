type FieldErrorProps = {
    id: string
    messages?: string[]
}

function FieldError({
    id,
    messages,
}: FieldErrorProps) {
    if (!messages || messages.length === 0) {
        return null
    }

    return (
        <div
            id={id}
            className="mt-2 space-y-1 text-sm text-red-600">

            {messages.map((message, index) => (
                <p key={`${id}-${index}`}>
                    {message}
                </p>
            ))}

        </div>
    )
}

export default FieldError