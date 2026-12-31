function HeroSection() {
    return (
        <section
            className="relative flex min-h-[420px] items-center
                       overflow-hidden bg-cover bg-center
                       px-6 py-16 pt-28 sm:px-10
                       md:min-h-[480px] md:pt-32 lg:px-16"
            style={{
                backgroundImage: "url('/images/Onevel-toppage.webp')",
            }}
        >
            {/* グラデーションオーバーレイ */}
            <div
                aria-hidden="true"
                className="absolute inset-0 bg-linear-to-r
                           from-black/65 via-black/30 to-transparent"
            />

            {/* キャッチコピー */}
            <div className="relative z-10 mx-auto w-full max-w-7xl">
                <div className="max-w-2xl text-white">
                    <h1
                        className="mb-6 font-onevel-serif
                                   text-3xl font-semibold leading-relaxed
                                   tracking-wide sm:text-4xl lg:text-5xl"
                    >
                        愛犬の笑顔が
                        <br />
                        次の旅の目的地
                    </h1>

                    <p
                        className="max-w-xl font-onevel-sans
                                   text-sm leading-loose
                                   sm:text-base lg:text-lg"
                    >
                        思いっきり走る、自然を歩く、特別な時間を楽しむ
                    </p><p
                        className="max-w-xl font-onevel-sans
                                   text-sm leading-loose
                                   sm:text-base lg:text-lg"
                    >
                    愛犬が喜ぶ体験から、次の旅の目的地を愛犬と一緒に探せるサイトです
                    </p>
                </div>
            </div>

            {/* ヒーロー下部の波型 */}
            <svg
                aria-hidden="true"
                viewBox="0 0 1440 60"
                preserveAspectRatio="none"
                className="pointer-events-none absolute
                        inset-x-0 bottom-0 z-20
                        h-8 w-full fill-onevel-cream
                        md:h-12"
            >
                <path d="M0 25
                        C160 -15 260 65 420 35
                        S700 -5 850 25
                        S1160 85 1440 10
                        V60 H0 Z" />
            </svg>
        </section>
    )
}

export default HeroSection