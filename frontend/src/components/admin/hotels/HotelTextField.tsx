type HotelTextFieldProps = {
    id: string
    label: string
    value: string
    onChange: (value: string) => void
    placeholder?: string
    multiline?: boolean
    rows?: number
}

const inputClassName =
    'w-full rounded-lg border border-gray-300 ' +
    'bg-white px-4 py-3 text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600'

function HotelTextField({
    id,
    label,
    value,
    onChange,
    placeholder,
    multiline = false,
    rows = 4,
}: HotelTextFieldProps) {
    return (
        <div>
            <label
                htmlFor={id}
                className="mb-2 block text-sm
                           font-medium text-gray-700">
                {label}
            </label>

            {multiline ? (
                <textarea
                    id={id}
                    rows={rows}
                    value={value}
                    onChange={(event) =>
                        onChange(event.target.value)
                    }
                    placeholder={placeholder}
                    className={inputClassName}
                />
            ) : (
                <input
                    id={id}
                    type="text"
                    value={value}
                    onChange={(event) =>
                        onChange(event.target.value)
                    }
                    placeholder={placeholder}
                    className={inputClassName}
                />
            )}
        </div>
    )
}

export default HotelTextField