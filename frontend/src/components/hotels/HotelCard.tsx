import { Link } from 'react-router'
import type { PublicHotelListItem } from '../../types/hotel'

type HotelCardProps = {
    hotel: PublicHotelListItem
    search?: string
}

function HotelCard({ hotel, search= '',}: HotelCardProps) {
    return (
        <article className="overflow-hidden rounded-xl bg-white shadow">
            <Link to={{
                pathname: `/hotels/${hotel.id}`,
                search,
                }}
                className="flex h-full flex-col sm:flex-row"
                >
                {/* 宿の画像 */}
                {hotel.image_url ?(
                <img
                    src={hotel.image_url}
                    alt={hotel.name}
                    loading="lazy"
                    className="aspect-[5/3] w-full object-cover sm:w-2/5"
                />
                ) : (
                <div className="flex aspect-[5/3] w-full items-center justify-center bg-green-100 text-gray-500 sm:w-2/5">
                    画像準備中
                </div>
                )}

                <div className="min-w-0 flex-1 space-y-3 p-4">
                    {/* 宿名 */}
                    <h2 className="text-lg font-bold text-gray-900">
                        {hotel.name}
                    </h2>

                    {/* 都道府県 */}
                    <p className="text-sm text-gray-600">
                        {hotel.prefecture_name}
                    </p>

                    {/* 宿の説明 */}
                    {hotel.description && (
                    <p className="line-clamp-3 text-sm text-gray-700">
                        {hotel.description}
                    </p>
                    )}

                    {/* 宿泊料金 */}
                    {hotel.price_summary && (
                        <p className="text-sm font-semibold text-gray-900">
                            {hotel.price_summary}
                        </p>
                    )}

                    {/* 体験カテゴリー */}
                    <div className="flex flex-wrap gap-2">
                        {hotel.experiences.map((experience) => (
                            <span key={experience.id}
                                className="rounded-full bg-green-100 px-3 py-1 text-xs text-green-800">
                                    {experience.name}
                            </span>
                        ))}
                    </div>

                    <p className="text-right text-sm font-medium text-green-700">
                        宿の詳細を見る →
                    </p>
                </div>
            </Link>
        </article>
    )
}

export default HotelCard