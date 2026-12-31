import Header from '../components/common/Header'
import { useEffect, useState } from 'react'
import { Link, useLocation, useParams } from 'react-router'
import { getPublicHotel, HotelApiError } from '../api/hotels'
import type { PublicHotelDetail } from '../types/hotel'
import HotelDetailTabs from '../components/hotels/detail/HotelDetailTabs'
import ExperienceSection from '../components/hotels/detail/ExperienceSection'
import DogConditionsSection from '../components/hotels/detail/DogConditionsSection'
import RoomPriceSection from '../components/hotels/detail/RoomPriceSection'
import FacilitiesSection from '../components/hotels/detail/FacilitiesSection'
import BasicInfoFaqSection from '../components/hotels/detail/BasicInfoFaqSection'
import HotelImageGallery from '../components/hotels/detail/HotelImageGallery'
import { orderHotelImages } from '../utils/hotelImageOrder'
import HotelReservationButton from '../components/hotels/detail/HotelReservationButton'

function PublicHotelDetailPage() {
     // URLから宿IDを取得
    const { id } = useParams<{ id: string }>()

    return (
        <PublicHotelDetailContent
            key={id}
            hotelId={Number(id)}
        />
    )
}

type PublicHotelDetailContentProps = {
    hotelId: number
}

function PublicHotelDetailContent({
    hotelId,
}: PublicHotelDetailContentProps) {

    // 宿一覧へ戻る際に検索条件を維持
    const { search } = useLocation()
    const hotelListPath = `/hotels${search}`

    // 検索時に選択された体験カテゴリーを取得
    const selectedExperienceSlugs =
        new URLSearchParams(search)
            .get('experiences')
            ?.split(',')
            .filter(Boolean) ?? []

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

    // 検索カテゴリーに応じた画像の表示順
    const orderedImages = hotel
        ? orderHotelImages(
            hotel.hotel_images,
            hotel.hotel_experiences,
            selectedExperienceSlugs,
        )
        : []

    return (
        <div className="min-h-screen bg-onevel-cream">
            <Header />

            <main className="mx-auto w-full max-w-7xl px-4 pt-6 pb-28
                             sm:px-6 sm:pt-10 lg:px-8 lg:pt-12">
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
                            <section className="rounded-xl bg-white p-4 shadow-sm sm:p-6">
                                {/* 宿名 */}
                                <h1 className="break-words text-2xl font-bold text-green-800 sm:text-3xl">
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

                            {/* 宿の画像ギャラリー */}
                            <HotelImageGallery
                                key={`${hotel.id}:${selectedExperienceSlugs.join(',')}`}
                                images={orderedImages}
                                hotelName={hotel.name}
                            />
                            {/* 固定タブ */}
                            <HotelDetailTabs />

                            {/* 宿の紹介・体験 */}
                            <ExperienceSection
                                hotel={hotel}
                                selectedExperienceSlugs={selectedExperienceSlugs}
                            />

                            {/* 愛犬条件 */}
                            <DogConditionsSection hotel={hotel} />

                            {/* 客室と料金 */}
                            <RoomPriceSection hotel={hotel} />

                            {/* 設備・アメニティ */}
                            <FacilitiesSection hotel={hotel} />

                            {/* 基本情報とFAQ */}
                            <BasicInfoFaqSection hotel={hotel} />

                            {/* 固定予約ボタン */}
                            <HotelReservationButton
                                reservationUrl={hotel.reservation_url}
                            />
                        
                        </div>
                    )}
            </main>
        </div>
    )
}

export default PublicHotelDetailPage