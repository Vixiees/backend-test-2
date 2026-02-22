require 'rails_helper'

RSpec.describe 'Api::V1::Reservations', type: :request do
  describe 'GET /api/v1/reservations' do
    let!(:reservation) { create(:reservation) }

    context 'with active reservations' do
      it 'returns list of active reservations' do
        get '/api/v1/reservations'

        expect(response).to have_http_status(:ok)
        expect(response.content_type).to include('application/json')
        expect(response.parsed_body['data']).to be_an(Array)
      end

      it 'does not include cancelled reservations' do
        create(:reservation, :cancelled)
        get '/api/v1/reservations'

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data'].size).to eq(1)
      end
    end
  end

  describe 'GET /api/v1/reservations/:id' do
    let(:reservation) { create(:reservation) }

    context 'when reservation exists' do
      it 'returns the reservation' do
        get "/api/v1/reservations/#{reservation.id}"

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data']['id']).to eq(reservation.id)
      end
    end

    context 'when reservation does not exist' do
      it 'returns 404' do
        get '/api/v1/reservations/99999'

        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body['message']).to include('not found')
      end
    end
  end

  describe 'POST /api/v1/reservations' do
    let(:room) { create(:room) }
    let(:user) { create(:user) }
    let(:valid_params) do
      {
        reservation: {
          room_id: room.id,
          user_id: user.id,
          title: 'Team Meeting',
          starts_at: Time.zone.now.next_occurring(:monday) \
            .change(hour: 10, min: 0),
          ends_at: Time.zone.now.next_occurring(:monday) \
            .change(hour: 11, min: 0)
        }
      }
    end

    context 'with valid parameters' do
      it 'creates a reservation' do
        post '/api/v1/reservations', params: valid_params

        expect(response).to have_http_status(:created)
        expect(Reservation.count).to eq(1)
      end

      it 'returns created reservation' do
        post '/api/v1/reservations', params: valid_params

        expect(response.parsed_body['data']['title']).to eq('Team Meeting')
      end
    end

    context 'with invalid parameters' do
      it 'fails when required fields missing' do
        post '/api/v1/reservations', \
          params: { reservation: { title: 'Meeting' } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to be_present
      end

      it 'fails when duration exceeds 4 hours' do
        invalid_params = valid_params.deep_dup
        invalid_params[:reservation][:ends_at] = \
          invalid_params[:reservation][:starts_at] + 5.hours

        post '/api/v1/reservations', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'fails outside business hours' do
        invalid_params = valid_params.deep_dup
        monday = Time.zone.now.next_occurring(:monday)
        invalid_params[:reservation][:starts_at] = \
          monday.change(hour: 8, min: 0)
        invalid_params[:reservation][:ends_at] = \
          monday.change(hour: 9, min: 0)

        post '/api/v1/reservations', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'fails on weekend' do
        invalid_params = valid_params.deep_dup
        saturday = Time.zone.now.next_occurring(:saturday)
        invalid_params[:reservation][:starts_at] = \
          saturday.change(hour: 10, min: 0)
        invalid_params[:reservation][:ends_at] = \
          saturday.change(hour: 11, min: 0)

        post '/api/v1/reservations', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'fails with overlapping reservations' do
        create(:reservation, room: room, user: user, \
          starts_at: valid_params[:reservation][:starts_at],
          ends_at: valid_params[:reservation][:ends_at])

        post '/api/v1/reservations', params: valid_params

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'fails when user exceeds reservation limit' do
        limited_user = create(:user)
        3.times do |i|
          monday = Time.zone.now.next_occurring(:monday)
          create(:reservation, user: limited_user, \
            starts_at: monday.change(hour: 10 + i, min: 0),
            ends_at: monday.change(hour: 11 + i, min: 0))
        end

        new_params = valid_params.deep_dup
        new_params[:reservation][:user_id] = limited_user.id

        post '/api/v1/reservations', params: new_params

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'succeeds when admin exceeds reservation limit' do
        admin = create(:user, :admin)
        4.times do |i|
          monday = Time.zone.now.next_occurring(:monday)
          create(:reservation, user: admin, \
            starts_at: monday.change(hour: 10 + i, min: 0),
            ends_at: monday.change(hour: 11 + i, min: 0))
        end

        new_params = valid_params.deep_dup
        new_params[:reservation][:user_id] = admin.id
        new_params[:reservation][:starts_at] = \
          Time.zone.now.next_occurring(:tuesday).change(hour: 10, min: 0)
        new_params[:reservation][:ends_at] = \
          Time.zone.now.next_occurring(:tuesday).change(hour: 11, min: 0)

        post '/api/v1/reservations', params: new_params

        expect(response).to have_http_status(:created)
      end
    end
  end

  describe 'PATCH /api/v1/reservations/:id/cancel' do
    let(:reservation) { create(:reservation) }
    let(:monday) { Time.zone.now.next_occurring(:monday) }

    context 'with valid cancellation' do
      it 'cancels reservation' do
        patch "/api/v1/reservations/#{reservation.id}/cancel"

        expect(response).to have_http_status(:ok)
        expect(reservation.reload.cancelled_at).to be_present
      end

      it 'allows admin to cancel near start time' do
        admin_reservation = create(:reservation, \
          user: create(:user, :admin), \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))

        patch "/api/v1/reservations/#{admin_reservation.id}/cancel"

        expect(response).to have_http_status(:ok)
      end
    end

    context 'with invalid cancellation' do
      it 'fails when already cancelled' do
        cancelled_reservation = create(:reservation, :cancelled)

        patch "/api/v1/reservations/#{cancelled_reservation.id}/cancel"

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['message']).to include('already cancelled')
      end

      it 'returns 404 when reservation not found' do
        patch '/api/v1/reservations/99999/cancel'

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
