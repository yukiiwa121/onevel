import Header from '../components/common/Header'
import { useEffect, useState } from 'react'
import { Link, useLocation, useParams } from 'react-router'
import { getPublicHotel, HotelApiError } from '../api/hotels'
import type { PublicHotelDetail } from '../types/hotel'
import HotelDetailTabs from '../components/hotels/detail/HotelDetailTabs'
import DetailSection from '../components/hotels/detail/DetailSection' 

function PublicHotelDetailPage() {
    // URLから宿IDを取得
    const { id } = useParams<{ id: string }>()
    const hotelId = Number(id)

    // 宿一覧へ戻る際に検索条件を維持
    const { search } = useLocation()
    const hotelListPath = `/hotels${search}`

    // 宿詳細の取得状態
    const [hotel, setHotel] = useState<PublicHotelDetail | null>(null)
    const [isLoading, setIsLoading] = useState(true)
    const [errorMessage, setErrorMessage] = useState('')
    const [errorStatus, setErrorStatus] = useState<number | null>(null)
    const [retryCount, setRetryCount] = useState(0)

    // 公開済みの宿詳細を取得
    useEffect(() => {
        const controller = new AbortController()

        async function fetchHotel() {
            setIsLoading(true)
            setHotel(null)
            setErrorMessage('')
            setErrorStatus(null)

            // 宿IDの妥当性を確認
            if (!Number.isSafeInteger(hotelId) || hotelId < 1) {
                setErrorMessage('宿が見つかりませんでした')
                setErrorStatus(404)
                setIsLoading(false)
                return
            }

            try {
                const response = await getPublicHotel(
                    hotelId,
                    controller.signal,
                )

                if (controller.signal.aborted) {
                    return
                }

                setHotel(response.hotel)
            } catch (error) {
                if (controller.signal.aborted) {
                    return
                }

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '宿詳細の取得に失敗しました',
                )

                setErrorStatus(
                    error instanceof HotelApiError
                        ? error.status
                        : null,
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void fetchHotel()

        return () => {
            controller.abort()
        }
    }, [hotelId, retryCount])

    return (
        <div className="min-h-screen bg-green-50">
            <Header />

            <main className="mx-auto max-w-7xl px-6 py-12">
                {/* 宿一覧へ戻る */}
                <Link
                    to={hotelListPath}
                    className="mb-6 inline-block font-medium text-green-700 hover:underline"
                >
                    ← 宿一覧へ戻る
                </Link>

                {/* 宿詳細の表示 */}
                {isLoading ? (
                    <div
                        role="status"
                        className="rounded-xl bg-white p-8 text-center text-gray-600"
                    >
                        宿情報を読み込んでいます...
                    </div>
                ) : errorStatus === 404 ? (
                    <div className="rounded-xl bg-white p-8 text-center">
                        <h1 className="mb-4 text-2xl font-bold text-gray-900">
                            宿が見つかりませんでした
                        </h1>

                        <p className="text-gray-600">
                            宿が削除されたか、現在公開されていない可能性があります。
                        </p>
                    </div>
                ) : errorMessage || !hotel ? (
                    <div
                        role="alert"
                        className="rounded-xl bg-white p-8 text-center"
                    >
                        <p className="text-red-600">
                            {errorMessage || '宿詳細の取得に失敗しました'}
                        </p>

                        <button
                            type="button"
                            onClick={() => setRetryCount((prev) => prev + 1)}
                            className="mt-4 rounded-lg bg-green-700 px-6 py-2 text-white hover:bg-green-800"
                        >
                            再取得する
                        </button>
                    </div>
                    ) : (
                        <div className="space-y-6">
                            {/* 宿の基本情報 */}
                            <section className="rounded-xl bg-white p-6 shadow-sm">
                                {/* 宿名 */}
                                <h1 className="text-3xl font-bold text-green-800">
                                    {hotel.name}
                                </h1>

                                {/* 都道府県・住所 */}
                                <div className="mt-3 space-y-1 text-sm text-gray-600">
                                    <p>{hotel.prefecture_name}</p>
                                    <p>{hotel.address}</p>
                                </div>

                                {/* 体験カテゴリー */}
                                <div className="mt-4 flex flex-wrap gap-2">
                                    {hotel.hotel_experiences.map((experience) => (
                                        <span
                                            key={experience.experience_id}
                                            className="rounded-full bg-green-100 px-4 py-2 text-sm font-medium text-green-800"
                                        >
                                            {experience.name}
                                        </span>
                                    ))}
                                </div>
                            </section>
                            {/* 固定タブ */}
                        <HotelDetailTabs />

                        {/* 宿の紹介・体験 */}
                        <DetailSection
                            id="experience"
                            title="宿の紹介・体験"
                        >
                            <p>宿の紹介・体験情報</p>
                        </DetailSection>

                        {/* 愛犬条件 */}
                        <DetailSection
                            id="dog-conditions"
                            title="愛犬条件"
                        >
                            <p>愛犬の受け入れ条件・宿泊条件</p>
                        </DetailSection>

                        {/* 客室と料金 */}
                        <DetailSection
                            id="room-price"
                            title="客室と料金"
                        >
                            <p>宿泊料金・愛犬の追加料金</p>
                        </DetailSection>

                        {/* 設備・アメニティ */}
                        <DetailSection
                            id="facilities"
                            title="設備・アメニティ"
                        >
                            <p>愛犬用・人用設備とアメニティ</p>
                        </DetailSection>

                        {/* 基本情報とFAQ */}
                        <DetailSection
                            id="basic-info-faq"
                            title="基本情報とFAQ"
                        >
                            <p>アクセス・基本情報・FAQ</p>
                        </DetailSection>
                        </div>
                    )}
            </main>
        </div>
    )
}

export default PublicHotelDetailPage