class Api::V1::GoalsController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_goal, only: [:show, :update, :destroy]

  # GET /api/v1/goals
  def index
    @goals = if params[:archived] == 'true'
               # Показываем завершенные цели (независимо от статуса архивации)
               current_user.goals.includes(:goal_actions).select { |goal| goal.completed? }.sort_by(&:created_at).reverse
             else
               # Показываем только активные и незавершенные цели
               current_user.goals.active.includes(:goal_actions).select { |goal| !goal.completed? }.sort_by(&:created_at).reverse
             end
    
    # Предзагружаем все активности пользователя одним запросом для оптимизации
    # Это нужно для методов days_completed_days_count и completed_days_count
    all_activities = current_user.activities.joins(:title).where.not(end_time: nil).includes(:title)
    
    # Кэшируем активности в переменной класса для использования в методах модели
    @goals.each do |goal|
      # Сохраняем предзагруженные активности в объекте goal для использования в методах
      goal.instance_variable_set(:@preloaded_activities, all_activities)
    end
    
    render json: @goals.map { |goal| format_goal(goal) }
  end

  # GET /api/v1/goals/:id
  def show
    render json: format_goal(@goal)
  end

  # POST /api/v1/goals
  def create
    @goal = current_user.goals.new(goal_params)
    
    if @goal.save
      render json: format_goal(@goal), status: :created
    else
      render json: { errors: @goal.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /api/v1/goals/:id
  def update
    if @goal.update(goal_params)
      render json: format_goal(@goal)
    else
      render json: { errors: @goal.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/goals/:id
  def destroy
    @goal.destroy
    head :no_content
  end

  # POST /api/v1/goals/:id/archive
  def archive
    @goal = current_user.goals.find(params[:id])
    @goal.update(archived: true)
    render json: format_goal(@goal)
  end

  # POST /api/v1/goals/:id/earn_prize
  def earn_prize
    @goal = current_user.goals.find(params[:id])
    if @goal.completed?
      @goal.update(prize_earned: true)
      render json: format_goal(@goal)
    else
      render json: { error: 'Goal is not completed yet' }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/goals/:id/claim_prize
  def claim_prize
    @goal = current_user.goals.find(params[:id])
    if @goal.prize_earned?
      @goal.update(prize_claimed: true)
      render json: format_goal(@goal)
    else
      render json: { error: 'Prize has not been earned yet' }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/goals/counter_action
  def counter_action
    @goal = current_user.goals.find(params[:id])
    
    unless @goal.counter_goal?
      render json: { error: 'This goal is not a counter goal' }, status: :unprocessable_entity
      return
    end
    
    # Читаем параметры из тела запроса
    request_body = JSON.parse(request.body.read)
    date = request_body['date'] ? Date.parse(request_body['date']) : Date.current
    action = request_body['action']
    value = request_body['value']
    
    Rails.logger.info "=== COUNTER DEBUG ==="
    Rails.logger.info "Goal ID: #{@goal.id}"
    Rails.logger.info "Goal type: #{@goal.goal_type}"
    Rails.logger.info "Is counter goal?: #{@goal.counter_goal?}"
    Rails.logger.info "Action: #{action}"
    Rails.logger.info "Date: #{date}"
    Rails.logger.info "Value: #{value}"
    Rails.logger.info "=== END DEBUG ==="
    
    case action
    when 'increment'
      @goal.increment_counter_for_date(date)
    when 'decrement'
      @goal.decrement_counter_for_date(date)
    when 'set'
      if value.nil?
        render json: { error: 'Value is required for set action' }, status: :unprocessable_entity
        return
      end
      @goal.set_counter_value_for_date(date, value)
    else
      render json: { error: 'Invalid action. Use increment, decrement, or set' }, status: :unprocessable_entity
      return
    end
    
    render json: format_goal(@goal)
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:id])
  end

  def goal_params
    params.require(:goal).permit(
      :title,
      :description,
      :start_date,
      :days_count,
      :prize_image,
      :archived,
      :prize_earned,
      :prize_claimed,
      :goal_type,
      :target_hours,
      :min_minutes_per_day,
      :target_count,
      :notes,
      weekdays: [],
      rest_dates: [],
      excluded_rest_dates: []
    )
  end

  def format_goal(goal)
    goal.as_json.merge({
      hashid: goal.hashid,
      end_date: goal.end_date,
      days_passed: goal.days_passed,
      progress_percentage: goal.progress_percentage,
      completed: goal.completed?,
      active: goal.active?,
      hours_completed: goal.hours_completed,
      target_hours: goal.target_hours,
      completed_days_count: goal.completed_days_count,
      days_completed_days_count: goal.days_completed_days_count,
      counter_completed_days: goal.counter_completed_days,
      total_counter_value: goal.total_counter_value,
      goal_actions: goal.goal_actions.map { |action| {
        id: action.id,
        title: action.title,
        url: action.url,
        description: action.description
      }},
      debug_info: goal.avoidance_goal? ? {
        goal_type: goal.goal_type,
        start_date: goal.start_date,
        end_date: goal.end_date,
        today: Date.current,
        end_date_for_calc: [Date.current - 1.day, goal.end_date].min,
        completed_days: goal.completed_days_count
      } : nil
    })
  end
end





