import type { ReactNode } from 'react'

type DetailSectionProps = {
    id: string
    title: string
    children: ReactNode
}

function DetailSection({
    id,
    title,
    children,
}: DetailSectionProps) {
    return (
        <section
            id={id}
            aria-labelledby={`${id}-heading`}
            className="scroll-mt-20 rounded-xl bg-white p-6 shadow-sm"
        >
            <h2
                id={`${id}-heading`}
                className="mb-4 border-b border-gray-200 pb-3
                           text-xl font-bold text-green-800"
            >
                {title}
            </h2>

            {children}
        </section>
    )
}

export default DetailSection