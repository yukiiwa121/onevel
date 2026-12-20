import type { HotelFormData } from '../../../types/hotel'
import HotelTextField from './HotelTextField'

type DogFacilitiesField =
    | 'dog_facilities'
    | 'dog_amenities'

type DogFacilitiesSectionProps = {
    formData: HotelFormData
    onChange: (
        field: DogFacilitiesField,
        value: string,
    ) => void
}

function DogFacilitiesSection({
    formData,
    onChange,
}: DogFacilitiesSectionProps) {
    return (
        <section
            aria-labelledby="dog-facilities-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="dog-facilities-heading"
                className="mb-6 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                愛犬用設備・アメニティ
            </h2>

            <div className="space-y-6">

                <HotelTextField
                    id="hotel-dog-facilities"
                    label="愛犬用設備"
                    value={formData.dog_facilities}
                    onChange={(value) =>
                        onChange('dog_facilities', value)
                    }
                    placeholder="ドッグラン、犬用プール、足洗い場、ケージなど"
                    multiline
                    rows={5}
                />

                <HotelTextField
                    id="hotel-dog-amenities"
                    label="愛犬用アメニティ"
                    value={formData.dog_amenities}
                    onChange={(value) =>
                        onChange('dog_amenities', value)
                    }
                    placeholder="トイレシート、食器、消臭スプレー、犬用タオルなど"
                    multiline
                    rows={5}
                />

            </div>
        </section>
    )
}

export default DogFacilitiesSection