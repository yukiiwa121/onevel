import type { HotelFormData } from '../../../types/hotel'
import HotelTextField from './HotelTextField'

type RoomPriceField =
    | 'price_summary'
    | 'dog_additional_fee'
    | 'check_in'
    | 'check_out'

type RoomPriceSectionProps = {
    formData: HotelFormData
    onChange: (
        field: RoomPriceField,
        value: string,
    ) => void
}

function RoomPriceSection({
    formData,
    onChange,
}: RoomPriceSectionProps) {
    return (
        <section
            aria-labelledby="room-price-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="room-price-heading"
                className="mb-6 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                客室と料金
            </h2>

            <div className="space-y-6">

                <HotelTextField
                    id="hotel-price-summary"
                    label="宿泊料金"
                    value={formData.price_summary}
                    onChange={(value) =>
                        onChange('price_summary', value)
                    }
                    placeholder="1泊2食付き 1名18,000円〜、客室タイプごとの料金など"
                    multiline
                />

                <HotelTextField
                    id="hotel-dog-additional-fee"
                    label="犬の追加料金"
                    value={formData.dog_additional_fee}
                    onChange={(value) =>
                        onChange('dog_additional_fee', value)
                    }
                    placeholder="1頭につき2,200円、2頭目以降1,100円など"
                    multiline
                    rows={3}
                />

                <div className="grid grid-cols-1 gap-4
                                sm:grid-cols-2">

                    <HotelTextField
                        id="hotel-check-in"
                        label="チェックイン"
                        value={formData.check_in}
                        onChange={(value) =>
                            onChange('check_in', value)
                        }
                        placeholder="15:00〜18:00"
                    />

                    <HotelTextField
                        id="hotel-check-out"
                        label="チェックアウト"
                        value={formData.check_out}
                        onChange={(value) =>
                            onChange('check_out', value)
                        }
                        placeholder="10:00まで"
                    />

                </div>
            </div>
        </section>
    )
}

export default RoomPriceSection