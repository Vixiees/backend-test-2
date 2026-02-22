require 'rails_helper'

RSpec.describe 'Api::V1::Users', type: :request do
  describe 'GET /api/v1/users' do
    let!(:users) { create_list(:user, 3) }

    it 'returns all users' do
      get '/api/v1/users'

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['data']).to be_an(Array)
      expect(response.parsed_body['data'].size).to eq(3)
    end

    it 'returns users with correct structure' do
      get '/api/v1/users'

      user_data = response.parsed_body['data'].first
      expect(user_data).to have_key('id')
      expect(user_data).to have_key('name')
      expect(user_data).to have_key('email')
    end
  end

  describe 'GET /api/v1/users/:id' do
    let(:user) { create(:user) }

    context 'when user exists' do
      it 'returns the user' do
        get "/api/v1/users/#{user.id}"

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['data']['id']).to eq(user.id)
        expect(response.parsed_body['data']['name']).to eq(user.name)
      end
    end

    context 'when user does not exist' do
      it 'returns 404' do
        get '/api/v1/users/99999'

        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body['message']).to include('not found')
      end
    end
  end

  describe 'POST /api/v1/users' do
    let(:valid_params) do
      {
        user: {
          name: 'John Doe',
          email: 'john@example.com',
          department: 'Engineering',
          max_capacity_allowed: 10,
          is_admin: false
        }
      }
    end

    context 'with valid parameters' do
      it 'creates a user' do
        post '/api/v1/users', params: valid_params

        expect(response).to have_http_status(:created)
        expect(User.count).to eq(1)
      end

      it 'returns created user' do
        post '/api/v1/users', params: valid_params

        expect(response.parsed_body['data']['name']).to eq('John Doe')
        expect(response.parsed_body['data']['email']).to eq('john@example.com')
      end

      it 'creates admin user' do
        admin_params = valid_params.deep_dup
        admin_params[:user][:is_admin] = true

        post '/api/v1/users', params: admin_params

        expect(response).to have_http_status(:created)
        expect(response.parsed_body['data']['is_admin']).to be true
      end
    end

    context 'with invalid parameters' do
      it 'fails when name is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user].delete(:name)

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/name/i))
      end

      it 'fails when email is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user].delete(:email)

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/email/i))
      end

      it 'fails when email format is invalid' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user][:email] = 'invalid-email'

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/email/i))
      end

      it 'fails with duplicate email' do
        create(:user, email: 'duplicate@example.com')

        duplicate_params = valid_params.deep_dup
        duplicate_params[:user][:email] = 'duplicate@example.com'

        post '/api/v1/users', params: duplicate_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/email/i))
      end

      it 'fails when department is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user].delete(:department)

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/department/i))
      end

      it 'fails when max_capacity_allowed is missing' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user].delete(:max_capacity_allowed)

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors'].join(' ')).to match(/capacity/i)
      end

      it 'fails when max_capacity_allowed is not positive' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user][:max_capacity_allowed] = 0

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors'].join(' ')).to match(/capacity/i)
      end

      it 'fails when name exceeds 100 characters' do
        invalid_params = valid_params.deep_dup
        invalid_params[:user][:name] = 'a' * 101

        post '/api/v1/users', params: invalid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['errors']).to include(match(/name/i))
      end
    end
  end
end
