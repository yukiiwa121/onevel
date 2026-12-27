const detailTabs = [
    { id: 'experience', label: '宿の紹介・体験' },
    { id: 'dog-conditions', label: '愛犬条件' },
    { id: 'room-price', label: '客室と料金' },
    { id: 'facilities', label: '設備・アメニティ' },
    { id: 'basic-info-faq', label: '基本情報とFAQ' },
] as const

function HotelDetailTabs() {
    function handleTabClick(id: string) {
        const section = document.getElementById(id)

        if (!section) return

        const prefersReducedMotion = window.matchMedia(
            '(prefers-reduced-motion: reduce)',
        ).matches

        section.scrollIntoView({
            behavior: prefersReducedMotion ? 'auto' : 'smooth',
            block: 'start',
        })
    }

    return (
        <nav
            aria-label="宿詳細のセクションナビゲーション"
            className="sticky top-0 z-30 rounded-lg bg-white shadow-sm"
        >
            <div className="flex overflow-x-auto">
                {detailTabs.map((tab) => (
                    <button
                        key={tab.id}
                        type="button"
                        onClick={() => handleTabClick(tab.id)}
                        className="flex-1 shrink-0 whitespace-nowrap
                                   border-b-2 border-transparent
                                   px-4 py-4 text-sm font-medium
                                   text-gray-700
                                   hover:border-green-700
                                   hover:bg-green-50
                                   hover:text-green-800
                                   focus-visible:outline-2
                                   focus-visible:-outline-offset-2
                                   focus-visible:outline-green-700"
                    >
                        {tab.label}
                    </button>
                ))}
            </div>
        </nav>
    )
}

export default HotelDetailTabs