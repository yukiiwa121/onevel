import DetailSection from './DetailSection'
import DetailItem from './DetailItem'
import DetailExternalLink from './DetailExternalLink'
import type { PublicHotelDetail } from '../../../types/hotel'
import SpotCategoryIcon from '../../common/SpotCategoryIcon'

type BasicInfoFaqSectionProps = {
    hotel: PublicHotelDetail
}

function BasicInfoFaqSection({
    hotel,
}: BasicInfoFaqSectionProps) {
    return (
        <DetailSection
            id="basic-info-faq"
            title="基本情報とFAQ"
        >
            <div className="space-y-6">

                {/* 基本情報 */}
                <div>
                    <h3 className="mb-3 font-bold text-gray-700">
                        基本情報
                    </h3>

                    <dl>
                        <DetailItem
                            label="住所"
                            value={hotel.address}
                        />

                        <DetailItem
                            label="電話番号"
                            value={hotel.phone}
                        />

                        <DetailItem
                            label="アクセス"
                            value={hotel.access_info}
                        />

                        <DetailItem
                            label="駐車場"
                            value={hotel.parking_info}
                        />

                        {/* 周辺スポット */}
                        {hotel.spots.length > 0 && (
                            <div className="border-b border-gray-100 py-3">
                                <dt className="mb-2 text-sm
                                            font-medium text-gray-500">
                                    周辺スポット
                                </dt>

                                <dd>
                                    <ul className="space-y-2">
                                        {hotel.spots.map((spot) => (
                                            <li
                                                key={spot.id}
                                                className="flex items-center gap-2
                                                        text-sm text-gray-900"
                                            >
                                                <SpotCategoryIcon
                                                    icon={spot.spot_category.icon}
                                                    color={spot.spot_category.color}
                                                    size={20}
                                                    className="shrink-0"
                                                />

                                                <span className="min-w-0 break-words">
                                                    {spot.name}
                                                </span>
                                            </li>
                                        ))}
                                    </ul>
                                </dd>
                            </div>
                        )}

                        <div className="border-b
                                        border-gray-100 py-3">
                            <dt className="mb-1 text-sm
                                           font-medium text-gray-500">
                                公式サイト
                            </dt>

                            <dd className="text-sm text-gray-900">
                                <DetailExternalLink
                                    url={hotel.website_url}
                                />
                            </dd>
                        </div>
                    </dl>
                </div>

                {/* FAQ */}
                <div className="border-t border-gray-200 pt-6">
                    <h3 className="mb-4 font-bold text-gray-700">
                        よくある質問（FAQ）
                    </h3>

                    {hotel.hotel_faqs.length === 0 ? (
                        <p className="text-sm text-gray-500">
                            よくある質問は登録されていません。
                        </p>
                    ) : (
                        <div className="space-y-3">
                            {hotel.hotel_faqs.map((faq) => (
                                <details
                                    key={faq.id}
                                    className="group rounded-lg border
                                               border-gray-200 bg-white"
                                >
                                    <summary
                                        className="flex cursor-pointer
                                                   list-none items-center
                                                   justify-between gap-3 p-4
                                                   text-sm font-medium
                                                   text-gray-900
                                                   hover:bg-green-50
                                                   [&::-webkit-details-marker]:hidden"
                                    >
                                        <span className="flex min-w-0 gap-2">
                                            <span className="shrink-0
                                                             font-bold
                                                             text-green-800">
                                                Q.
                                            </span>

                                            <span className="whitespace-pre-wrap
                                                             break-words">
                                                {faq.question}
                                            </span>
                                        </span>

                                        <span
                                            aria-hidden="true"
                                            className="shrink-0 text-green-700
                                                       transition-transform
                                                       group-open:rotate-180
                                                       motion-reduce:transition-none"
                                        >
                                            ▼
                                        </span>
                                    </summary>

                                    <div className="flex gap-2 border-t
                                                    border-gray-200 p-4
                                                    text-sm text-gray-700">
                                        <span className="shrink-0
                                                         font-bold
                                                         text-green-800">
                                            A.
                                        </span>

                                        <p className="min-w-0
                                                      whitespace-pre-wrap
                                                      break-words
                                                      leading-relaxed">
                                            {faq.answer}
                                        </p>
                                    </div>
                                </details>
                            ))}
                        </div>
                    )}
                </div>
            </div>
        </DetailSection>
    )
}

export default BasicInfoFaqSection