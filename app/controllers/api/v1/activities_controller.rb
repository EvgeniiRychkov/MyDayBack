class Api::V1::ActivitiesController < ApplicationController
  before_action :set_activity, only: [:show, :update, :destroy]

  def index
    start_date = params[:start_date] ? Date.parse(params[:start_date]) : Date.current.beginning_of_week
    end_date = params[:end_date] ? Date.parse(params[:end_date]) : start_date.end_of_week
    
    @activities = Activity.where(start_time: start_date.beginning_of_day..end_date.end_of_day)
                         .order(:start_time)
    
    render json: @activities
  end

  def show
    render json: @activity
  end

  def create
    @activity = Activity.new(activity_params)
    
    if @activity.save
      render json: @activity, status: :created
    else
      render json: { errors: @activity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @activity.update(activity_params)
      render json: @activity
    else
      render json: { errors: @activity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @activity.destroy
    head :no_content
  end

  # Получить текущую активную задачу
  def current
    @current_activity = Activity.where(end_time: nil).first
    render json: @current_activity
  end

  # Остановить текущую активную задачу
  def stop_current
    @current_activity = Activity.where(end_time: nil).first
    
    if @current_activity
      @current_activity.update(end_time: Time.current)
      render json: @current_activity
    else
      render json: { error: 'No active activity found' }, status: :not_found
    end
  end

  private

  def set_activity
    @activity = Activity.find(params[:id])
  end

  def activity_params
    params.require(:activity).permit(:description, :start_time, :end_time, :color)
  end
end
