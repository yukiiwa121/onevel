import type { ReactNode } from 'react'

type SpotCategoryIconProps = {
    icon: string
    color: string
    size?: number
    className?: string
}

// カテゴリーに対応するSVGを取得
function getIconContent(icon: string): ReactNode {
    switch (icon) {
        case 'hospital':
            return (
                <>
                    <rect x="3" y="3" width="18" height="18" rx="3" />
                    <path d="M12 8v8M8 12h8" />
                </>
            )

        case 'utensils':
            return (
                <>
                    <path d="M4 3v6a3 3 0 0 0 6 0V3" />
                    <path d="M7 3v18" />
                    <path d="M20 3c-4 2-5 6-5 10h5M20 3v18" />
                </>
            )

        case 'coffee':
            return (
                <>
                    <path d="M3 8h14v5a5 5 0 0 1-5 5H8a5 5 0 0 1-5-5Z" />
                    <path d="M17 9h2a3 3 0 0 1 0 6h-2" />
                    <path d="M3 22h17M7 2v3M12 2v3" />
                </>
            )

        case 'dog':
            return (
                <>
                    <path d="M7 5 3 8v7l4-2M17 5l4 3v7l-4-2" />
                    <path d="M7 5h10v12a5 5 0 0 1-10 0Z" />
                    <path d="M10 10h.01M14 10h.01" />
                    <path d="M10 14h4l-2 2Z" />
                </>
            )

        case 'trees':
            return (
                <>
                    <path d="m9 2-5 7h3l-5 7h14l-5-7h3Z" />
                    <path d="M9 16v6" />
                    <path d="m17 5 5 8h-3l3 5h-6M18 18v4" />
                </>
            )

        case 'waves':
            return (
                <>
                    <path d="M2 6c3-4 7 4 10 0s7 4 10 0" />
                    <path d="M2 12c3-4 7 4 10 0s7 4 10 0" />
                    <path d="M2 18c3-4 7 4 10 0s7 4 10 0" />
                </>
            )

        case 'camera':
            return (
                <>
                    <path d="M8 5 10 2h4l2 3h4a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2Z" />
                    <circle cx="12" cy="13" r="4" />
                </>
            )

        case 'shopping-bag':
            return (
                <>
                    <path d="M4 7h16l1 14H3Z" />
                    <path d="M8 9V6a4 4 0 0 1 8 0v3" />
                </>
            )

        case 'store':
            return (
                <>
                    <path d="M3 9 5 3h14l2 6" />
                    <path d="M3 9v2a3 3 0 0 0 6 0 3 3 0 0 0 6 0 3 3 0 0 0 6 0V9Z" />
                    <path d="M5 14v7h14v-7M10 21v-6h4v6" />
                </>
            )

        case 'scissors':
            return (
                <>
                    <circle cx="6" cy="6" r="3" />
                    <circle cx="6" cy="18" r="3" />
                    <path d="m8 8 13 13M8 16 21 3" />
                </>
            )

        case 'map-pin':
        default:
            return (
                <>
                    <path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 1 1 16 0Z" />
                    <circle cx="12" cy="10" r="3" />
                </>
            )
    }
}
function SpotCategoryIcon({
    icon,
    color,
    size = 20,
    className,
}: SpotCategoryIconProps) {
    return (
        <svg
            xmlns="http://www.w3.org/2000/svg"
            width={size}
            height={size}
            viewBox="0 0 24 24"
            fill="none"
            stroke={color}
            strokeWidth={1.8}
            strokeLinecap="round"
            strokeLinejoin="round"
            className={className}
            aria-hidden="true"
            focusable="false"
        >
            {getIconContent(icon)}
        </svg>
    )
}

export default SpotCategoryIcon