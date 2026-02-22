require 'rails_helper'

RSpec.describe 'Api::V1::Rooms', type: :request do
  describe 'GET /api/v1/rooms' do
    let!(:rooms) { create_list(:room, 3) }

    it 'returns all rooms' do
      get '/api/v1/rooms'

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['data']).to be_an(Array)
      expect(response.parsed_body['data'].size).to eq(3)
    end

    it 'returns rooms with correct structure' do
      get '/api/v1/rooms'

      room_data = response.parsed_body['data'].first
      expect(room_data).to have_key('id')
      expect(room_data).to have_key('name')
      expect(room_data).to have_key('capacity')
    end
  end

  describe 'GET /api/v1/rooms/:id' do
    let(:room) { create(:room) }

    context 'when room exists' do
      it 'returns the room' do
        get "/api/v1/rooms/#{room.id}"

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data']['id']).to eq(room.id)
        expect(response.parsed_body['data']['name']).to eq(room.name)
      end
    end

    context 'when room does not exist' do
      it 'returns 404' do
        get '/api/v1/rooms/99999'

        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body['message']).to include('not found')
      end
    end
  end

  describe 'POST /api/v1/rooms' do
    let(:admin_user) { create(:user, :admin) }
    let(:regular_user) { create(:user) }
    let(:valid_params) do
      {
        room: {
          name: 'Conference Room A',
          capacity: 10,
          has_projector: true,
          has_video_conference: false,
          floor: 2
        },
        user_id: admin_user.id
      }
    end

    context 'with valid parameters and admin user' do
      it 'creates a room' do
        post '/api/v1/rooms', params: valid_params

        expect(response).to have_http_status(:created)
        expect(Room.count).to eq(1)
      end

      it 'returns created room' do
        post '/api/v1/rooms', params: valid_params

        expect(response.parsed_body['data']['name']).to eq('Conference Room A')
        expect(response.parsed_body['data']['capacity']).to eq(10)
      end

      it 'creates fully equipped room' do
        equipped_params = valid_params.deep_dup
        equipped_params[:room][:has_video_conference] = true

        post '/api/v1/rooms', params: equipped_params

        expect(response).to have_http_status(:created)
        expect(response.parsed_body['data']['has_projector']).to be true
        expect(response.parsed_body['data']['has_video_conference']).to be true
      end
    end

    context 'with non-admin user' do
      it 'returns 403 forbidden' do
        unauthorized_params = valid_params.deep_dup
        unauthorized_params[:user_id] = regular_user.id

        post '/api/v1/rooms', params: unauthorized_params

        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body['message']).to include('Unauthorized')
      end

      it 'does not create room' do
        unauthorized_params = valid_params.deep_dup
        unauthorized_params[:user_id] = regular_user.id

        post '/api/v1/rooms', params: unauthorized_params

        expect(Room.count).to eq(0)
      end
    end

    context 'with invalid parameters' do
      it 'fails when name is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:room].delete(:name)

        post '/api/v1/rooms', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/name/i))
      end

      it 'fails when capacity is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:room].delete(:capacity)

        post '/api/v1/rooms', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/capacity/i))
      end

      it 'fails when capacity is not positive' do
        invalid_params = valid_params.deep_dup
        invalid_params[:room][:capacity] = 0

        post '/api/v1/rooms', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/capacity/i))
      end

      it 'fails when floor is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:room].delete(:floor)

        post '/api/v1/rooms', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/floor/i))
      end

      it 'fails when floor is not positive' do
        invalid_params = valid_params.deep_dup
        invalid_params[:room][:floor] = 0

        post '/api/v1/rooms', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/floor/i))
      end

      it 'fails when name exceeds 100 characters' do
        invalid_params = valid_params.deep_dup
        invalid_params[:room][:name] = 'a' * 101

        post '/api/v1/rooms', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/name/i))
      end
    end
  end

  describe 'GET /api/v1/rooms/:id/availability' do
    let(:room) { create(:room) }
    let(:monday) { Time.zone.now.next_occurring(:monday).to_date }

    context 'when room is available' do
      it 'returns available true' do
        get "/api/v1/rooms/#{room.id}/availability", \
          params: { date: monday.to_s }

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data']['available']).to be true
      end
    end

    context 'when room has active reservations' do
      it 'returns available false' do
        create(:reservation, room: room, \
          starts_at: monday.to_datetime.change(hour: 10),
          ends_at: monday.to_datetime.change(hour: 11))

        get "/api/v1/rooms/#{room.id}/availability", \
          params: { date: monday.to_s }

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data']['available']).to be false
      end
    end

    context 'with invalid date' do
      it 'handles invalid date gracefully' do
        get "/api/v1/rooms/#{room.id}/availability", \
          params: { date: 'invalid-date' }

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data']).to have_key('available')
      end
    end

    context 'when room does not exist' do
      it 'returns 404' do
        get '/api/v1/rooms/99999/availability', \
          params: { date: monday.to_s }

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
