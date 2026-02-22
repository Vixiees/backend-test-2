class Api::V1::UsersController < ApplicationController
  before_action :set_user, only: [:show]

  def index
    render json: JsonFormatter.collection(items: User.all), status: :ok
  end

  def show
    render json: JsonFormatter.success(data: @user), status: :ok
  end

  def create
    user = User.new(user_params)
    if user.save
      render json: JsonFormatter.success(data: user), status: :created
    else
      render json: JsonFormatter.error(
                     message: "Failed to create user",
                     status_code: 422,
                     errors: user.errors.full_messages
                   ),
             status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      render json: JsonFormatter.error(message: "User not found", status_code: 404),
             status: :not_found
  end

  def user_params
    params.require(:user)
          .permit(:name, :email, :department, :max_capacity_allowed, :is_admin)
  end
end
