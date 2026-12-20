class Api::V1::DogBreedsController < ApplicationController
    def index
        dog_breeds = DogBreed.order(:size, :id)

        render json: {
            dog_breeds: dog_breeds.as_json(
                only: [ :id, :name, :size ])
            }, status: :ok
    end
end
