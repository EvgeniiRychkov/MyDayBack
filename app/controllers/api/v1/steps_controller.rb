class Api::V1::StepsController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_todo
  before_action :set_step, only: [:show, :update, :destroy]
  
  # GET /api/v1/todos/:todo_id/steps
  def index
    @steps = @todo.steps.ordered
    
    render json: @steps.map { |step| format_step(step) }
  end
  
  # GET /api/v1/todos/:todo_id/steps/:id
  def show
    render json: format_step(@step)
  end
  
  # POST /api/v1/todos/:todo_id/steps
  def create
    @step = @todo.steps.new(step_params)
    
    # Устанавливаем позицию как последнюю
    max_position = @todo.steps.maximum(:position) || 0
    @step.position = max_position + 1
    
    if @step.save
      render json: format_step(@step), status: :created
    else
      render json: { errors: @step.errors.full_messages }, status: :unprocessable_entity
    end
  end
  
  # PATCH/PUT /api/v1/todos/:todo_id/steps/:id
  def update
    if @step.update(step_params)
      render json: format_step(@step)
    else
      render json: { errors: @step.errors.full_messages }, status: :unprocessable_entity
    end
  end
  
  # DELETE /api/v1/todos/:todo_id/steps/:id
  def destroy
    @step.destroy
    head :no_content
  end
  
  # POST /api/v1/todos/:todo_id/steps/reorder
  def reorder
    step_ids = params[:step_ids]
    
    if step_ids.present?
      step_ids.each_with_index do |step_id, index|
        step = @todo.steps.find_by(id: step_id)
        step&.update_column(:position, index)
      end
    end
    
    @steps = @todo.steps.ordered
    render json: @steps.map { |step| format_step(step) }
  end
  
  private
  
  def set_todo
    @todo = current_user.todos.find(params[:todo_id])
  end
  
  def set_step
    @step = @todo.steps.find(params[:id])
  end
  
  def step_params
    params.require(:step).permit(:title, :completed, :position)
  end
  
  def format_step(step)
    step.as_json.merge({
      hashid: step.hashid
    })
  end
end














