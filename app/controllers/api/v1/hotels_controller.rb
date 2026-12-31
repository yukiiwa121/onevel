module Api
    module V1
        class HotelsController < ApplicationController
            def index
                hotels = Hotel.published.includes(
                    :prefecture,
                    :experiences,
                    hotel_images: { image_attachment: :blob }
                ).order(updated_at: :desc, id: :desc)

                # 体験カテゴリーによる絞り込み
                if params[:experiences].present?
                    experience_slugs = params[:experiences].to_s.split(",")
                        .map(&:strip).reject(&:blank?).uniq

                    hotels = hotels.where(
                        id: HotelExperience.joins(:experience)
                            .where(experiences: { slug: experience_slugs })
                            .select(:hotel_id)
                    )
                end

                # 犬種による絞り込み
                if params.key?(:dog_breed_ids)
                    raw_ids = params[:dog_breed_ids]

                    unless raw_ids.is_a?(String)
                        return render json: {
                            error: "犬種IDの指定が正しくありません"
                        }, status: :bad_request
                    end

                    dog_breed_ids = raw_ids.split(",", -1).map(&:strip).uniq

                    unless dog_breed_ids.any? &&
                        dog_breed_ids.all? { |id| id.match?(/\A[1-9][0-9]{0,18}\z/) }
                        return render json: {
                            error: "犬種IDの指定が正しくありません"
                        }, status: :bad_request
                    end

                    if dog_breed_ids.size > 3
                        return render json: {
                            error: "犬種は最大3種類まで指定できます"
                        }, status: :bad_request
                    end

                    dog_breeds = DogBreed.where(id: dog_breed_ids).to_a

                    if dog_breeds.size != dog_breed_ids.size
                        return render json: {
                            error: "存在しない犬種が指定されています"
                        }, status: :bad_request
                    end

                    dog_breeds.each do |dog_breed|
                        hotels = hotels.accepting_dog_breed(dog_breed)
                    end
                end

                # 都道府県による絞り込み
                if params.key?(:prefecture_ids)
                    raw_ids = params[:prefecture_ids]

                    unless raw_ids.is_a?(String)
                        return render json: {
                            error: "都道府県IDの指定が正しくありません"
                        }, status: :bad_request
                    end

                    prefecture_ids = raw_ids.split(",", -1).map(&:strip).uniq

                    unless prefecture_ids.any? &&
                        prefecture_ids.all? { |id| id.match?(/\A[1-9][0-9]{0,18}\z/) }
                        return render json: {
                            error: "都道府県IDの指定が正しくありません"
                        }, status: :bad_request
                    end

                    if prefecture_ids.size > 47
                        return render json: {
                            error: "都道府県は最大47件まで指定できます"
                        }, status: :bad_request
                    end

                    if Prefecture.where(id: prefecture_ids).count != prefecture_ids.size
                        return render json: {
                            error: "存在しない都道府県が指定されています"
                        }, status: :bad_request
                    end

                    hotels = hotels.where(prefecture_id: prefecture_ids)
                end

                page = [ params[:page].to_s.to_i, 1 ].max

                hotels = hotels.page(page).per(20)

                render json: {
                    hotels: hotels.map { |hotel| hotel_list_json(hotel) },
                    pagination: {
                        current_page: hotels.current_page,
                        per_page: hotels.limit_value,
                        total_count: hotels.total_count,
                        total_pages: hotels.total_pages
                    }
                }, status: :ok
            end

            def show
                hotel = Hotel.published.includes(
                    :prefecture,
                    :hotel_faqs,
                    hotel_spots: { spot: :spot_category },
                    hotel_experiences: :experience,
                    hotel_dog_acceptances: :dog_breed,
                    hotel_images: { image_attachment: :blob }
                ).find(params[:id])

                render json: {
                    hotel: hotel_detail_json(hotel)
                }, status: :ok
             rescue ActiveRecord::RecordNotFound
                render json: {
                    error: "宿が見つかりませんでした"
                }, status: :not_found
            end

            private

            def hotel_list_json(hotel)
                primary_image = hotel.hotel_images
                    .select { |hotel_image| hotel_image.image.attached? }
                    .min_by do |hotel_image|
                        [
                            hotel_image.is_primary? ? 0 : 1,
                            hotel_image.sort_order,
                            hotel_image.id
                        ]
                    end

                {
                    id: hotel.id,
                    name: hotel.name,
                    prefecture_name: hotel.prefecture.name,
                    address: hotel.address,
                    description: hotel.description,
                    price_summary: hotel.price_summary,
                    experiences: hotel.experiences.as_json(
                        only: %i[id name slug]
                    ),
                    image_url: primary_image ? rails_blob_path(
                        primary_image.image,
                        only_path: true
                    ) : nil
                }
            end

            def hotel_detail_json(hotel)
                hotel.as_json(
                    only: %i[
                        id
                        name
                        prefecture_id
                        address
                        description
                        phone
                        price_summary
                        dog_additional_fee
                        check_in
                        check_out
                        dog_stay_conditions
                        accepts_small_dogs
                        accepts_medium_dogs
                        accepts_large_dogs
                        accepts_giant_dogs
                        facilities
                        amenities
                        parking_info
                        access_info
                        dog_facilities
                        dog_amenities
                        reservation_url
                        website_url
                    ]
                    ).merge(
                        prefecture_name: hotel.prefecture.name,

                        spots: hotel.hotel_spots
                            .select { |item| item.spot.published? }
                            .sort_by { |item| [ item.sort_order, item.id ] }
                            .map do |item|
                                {
                                    id: item.spot.id,
                                    name: item.spot.name,
                                    spot_category: {
                                        icon: item.spot.spot_category.icon,
                                        color: item.spot.spot_category.color
                                    }
                                }
                            end,

                        hotel_experiences: hotel.hotel_experiences.map do |item|                        {
                            experience_id: item.experience_id,
                            name: item.experience.name,
                            slug: item.experience.slug,
                            description: item.description
                        }
                    end,
                    hotel_dog_acceptances: hotel.hotel_dog_acceptances.map do |item|
                        {
                            dog_breed_id: item.dog_breed_id,
                            name: item.dog_breed.name,
                            size: item.dog_breed.size,
                            accepted: item.accepted,
                            max_dogs: item.max_dogs,
                            weight_limit: item.weight_limit,
                            notes: item.notes
                        }
                    end,
                    hotel_faqs: hotel.hotel_faqs.sort_by { |faq|
                        [ faq.sort_order, faq.id ]
                    }.as_json(
                        only: %i[id question answer sort_order]
                    ),
                    hotel_images: hotel.hotel_images
                        .select { |item| item.image.attached? }
                        .sort_by { |item| [ item.sort_order, item.id ] }
                        .map do |item|
                            {
                                id: item.id,
                                image_url: rails_blob_path(
                                    item.image,
                                    only_path: true
                                ),
                                experience_id: item.experience_id,
                                caption: item.caption,
                                sort_order: item.sort_order,
                                is_primary: item.is_primary
                            }
                        end
                )
            end
        end
    end
end
