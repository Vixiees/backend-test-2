class Api::V1::RoomsController < ApplicationController
  before_action :set_room, only: [:show, :availability]
  before_action :authorize_admin!, only: [:create]

  def index
    render json: JsonFormatter.collection(items: Room.all)
  end

  def show
    render json: JsonFormatter.success(data: @room)
  end

  def create
    @room = Room.new(room_params)
    if @room.save
      render json: JsonFormatter.success(data: @room), status: :created
    else
      render json: JsonFormatter.error(
                     message: "Failed to create room",
                     errors: @room.errors.full_messages
                   ),
             status: :unprocessable_entity
    end
  end

  def availability
    reservations = @room.reservations.active.where('ends_at >= ?', formatted_date)
    render json: JsonFormatter.success(data: {
      room: @room,
      date: formatted_date,
      available: reservations.empty?
    })
  end

  private

  def set_room
    @room = Room.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      render json: JsonFormatter.error(message: "Room not found", status_code: 404),
             status: :not_found
  end

  def authorize_admin!
    user = User.find_by(id: params[:user_id])

    return if user&.is_admin?

    render json: JsonFormatter.error(message: "Unauthorized", status_code: 403),
           status: :forbidden
  end

  def room_params
    params.require(:room).permit(:name, :capacity, :has_projector, :has_video_conference, :floor)
  end

  def formatted_date
    return nil unless params[:date].present?

    Date.parse(params[:date]) rescue nil
  end
end
