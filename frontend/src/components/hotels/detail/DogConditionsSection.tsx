import DetailSection from './DetailSection'
import DetailItem from './DetailItem'
import AcceptanceStatus from './AcceptanceStatus'
import type { PublicHotelDetail } from '../../../types/hotel'

type DogConditionsSectionProps = {
    hotel: PublicHotelDetail
}

function DogConditionsSection({
    hotel,
}: DogConditionsSectionProps) {
    const sizeAcceptances = [
        {
            label: '小型犬',
            accepted: hotel.accepts_small_dogs,
        },
        {
            label: '中型犬',
            accepted: hotel.accepts_medium_dogs,
        },
        {
            label: '大型犬',
            accepted: hotel.accepts_large_dogs,
        },
        {
            label: '超大型犬',
            accepted: hotel.accepts_giant_dogs,
        },
    ]

    return (
        <DetailSection
            id="dog-conditions"
            title="愛犬条件"
        >
            <div className="space-y-6">

                {/* サイズ別受け入れ条件 */}
                <div>
                    <h3 className="mb-4 font-bold text-gray-700">
                        サイズ別受け入れ条件
                    </h3>

                    <div className="grid grid-cols-2 gap-3
                                    sm:grid-cols-4">
                        {sizeAcceptances.map((size) => (
                            <div
                                key={size.label}
                                className="rounded-lg border
                                           border-gray-200 p-4"
                            >
                                <p className="mb-2 text-sm
                                              font-medium text-gray-700">
                                    {size.label}
                                </p>

                                <AcceptanceStatus
                                    accepted={size.accepted}
                                />
                            </div>
                        ))}
                    </div>
                </div>

                {/* 犬種別受け入れ条件 */}
                <div className="border-t border-gray-200 pt-6">
                    <h3 className="mb-3 font-bold text-gray-700">
                        犬種別受け入れ条件
                    </h3>

                    <p className="mb-4 text-sm text-gray-600">
                        犬種別の条件が登録されている場合は、
                        サイズ別の条件より優先されます。
                    </p>

                    {hotel.hotel_dog_acceptances.length === 0 ? (
                        <p className="text-sm text-gray-500">
                            犬種別の個別条件は登録されていません。
                            サイズ別の条件をご確認ください。
                        </p>
                    ) : (
                        <div className="space-y-3">
                            {hotel.hotel_dog_acceptances.map(
                                (acceptance) => (
                                    <div
                                        key={acceptance.dog_breed_id}
                                        className="rounded-lg border
                                                   border-gray-200 p-4"
                                    >
                                        <div className="flex flex-wrap
                                                        items-center
                                                        justify-between gap-2">
                                            <h4 className="font-medium
                                                           text-gray-900">
                                                {acceptance.name}
                                            </h4>

                                            <AcceptanceStatus
                                                accepted={acceptance.accepted}
                                            />
                                        </div>

                                        {acceptance.accepted && (
                                            <dl className="mt-2">
                                                <DetailItem
                                                    label="頭数制限"
                                                    value={
                                                        acceptance.max_dogs !== null
                                                            ? `${acceptance.max_dogs}頭`
                                                            : null
                                                    }
                                                />

                                                <DetailItem
                                                    label="体重制限"
                                                    value={acceptance.weight_limit}
                                                />

                                                <DetailItem
                                                    label="注意事項"
                                                    value={acceptance.notes}
                                                />
                                            </dl>
                                        )}
                                    </div>
                                ),
                            )}
                        </div>
                    )}
                </div>

                {/* 愛犬の宿泊条件 */}
                <div className="border-t border-gray-200 pt-6">
                    <h3 className="mb-3 font-bold text-gray-700">
                        愛犬の宿泊条件
                    </h3>

                    <p className="whitespace-pre-wrap break-words
                                  text-sm leading-relaxed text-gray-700">
                        {hotel.dog_stay_conditions?.trim()
                            ? hotel.dog_stay_conditions
                            : '愛犬の宿泊条件は登録されていません。'}
                    </p>
                </div>
            </div>
        </DetailSection>
    )
}

export default DogConditionsSection