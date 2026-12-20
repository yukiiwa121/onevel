import type { HotelFormData } from '../../../types/hotel'
import HotelTextField from './HotelTextField'

type FacilitiesField =
    | 'facilities'
    | 'amenities'
    | 'parking_info'
    | 'access_info'

type FacilitiesSectionProps = {
    formData: HotelFormData
    onChange: (
        field: FacilitiesField,
        value: string,
    ) => void
}

function FacilitiesSection({
    formData,
    onChange,
}: FacilitiesSectionProps) {
    return (
        <section
            aria-labelledby="facilities-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="facilities-heading"
                className="mb-6 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                宿の設備・基本情報
            </h2>

            <div className="space-y-6">

                <HotelTextField
                    id="hotel-facilities"
                    label="宿の設備"
                    value={formData.facilities}
                    onChange={(value) =>
                        onChange('facilities', value)
                    }
                    placeholder="大浴場、レストラン、無料Wi-Fiなど"
                    multiline
                />

                <HotelTextField
                    id="hotel-amenities"
                    label="宿のアメニティ"
                    value={formData.amenities}
                    onChange={(value) =>
                        onChange('amenities', value)
                    }
                    placeholder="バスタオル、歯ブラシ、シャンプーなど"
                    multiline
                />

                <HotelTextField
                    id="hotel-parking-info"
                    label="駐車場"
                    value={formData.parking_info}
                    onChange={(value) =>
                        onChange('parking_info', value)
                    }
                    placeholder="無料駐車場20台、予約不要など"
                    multiline
                    rows={3}
                />

                <HotelTextField
                    id="hotel-access-info"
                    label="アクセス"
                    value={formData.access_info}
                    onChange={(value) =>
                        onChange('access_info', value)
                    }
                    placeholder="最寄り駅から車で15分、高速道路ICから約10分など"
                    multiline
                />

            </div>
        </section>
    )
}

export default FacilitiesSection