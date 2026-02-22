class Api::V1::ReservationsController < ApplicationController
  before_action :set_reservation, only: %i[show cancel]
  before_action :check_reservation_cancelled, only: %i[cancel]

  def index
    render json: JsonFormatter.collection(items: Reservation.active)
  end

  def show
    render json: JsonFormatter.success(data: @reservation)
  end

  def create
    @reservation = Reservation.new(reservation_params)

    if @reservation.save
      render json: JsonFormatter.success(data: @reservation), status: :created
    else
      render json: JsonFormatter.error(
                     message: "Failed to create reservation",
                     status_code: 422,
                     errors: @reservation.errors.full_messages
                   ),
             status: :unprocessable_entity
    end
  end

  def cancel
    @reservation.cancelled_at = Time.current

    if @reservation.save
      render json: JsonFormatter.success(data: @reservation)
    else
      render json: JsonFormatter.error(
                     message: "Failed to cancel reservation",
                     status_code: 422,
                     errors: @reservation.errors.full_messages
                   ),
             status: :unprocessable_entity
    end
  end

  private

  def set_reservation
    @reservation = Reservation.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      render json: JsonFormatter.error(message: "Reservation not found", status_code: 404),
             status: :not_found
  end

  def check_reservation_cancelled
    return if @reservation.cancelled_at.nil?

    render json: JsonFormatter.error(
                   message: "Reservation is already cancelled",
                   status_code: 422
                 ),
           status: :unprocessable_entity
  end

  def reservation_params
    params.require(:reservation)
          .permit(:room_id, :user_id, :starts_at, :ends_at, :title, :recurring, :recurring_until)
  end
end
