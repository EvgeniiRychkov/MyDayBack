class Api::V1::TodosController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_todo, only: [:show, :update, :destroy]
  
  # GET /api/v1/todos
  def index
    @todos = current_user.todos.includes(:steps).ordered
    
    render json: @todos.map { |todo| format_todo(todo) }
  end
  
  # GET /api/v1/todos/:id
  def show
    render json: format_todo(@todo)
  end
  
  # POST /api/v1/todos
  def create
    @todo = current_user.todos.new(todo_params)
    
    # Устанавливаем позицию как последнюю
    max_position = current_user.todos.maximum(:position) || 0
    @todo.position = max_position + 1
    
    if @todo.save
      render json: format_todo(@todo), status: :created
    else
      render json: { errors: @todo.errors.full_messages }, status: :unprocessable_entity
    end
  end
  
  # PATCH/PUT /api/v1/todos/:id
  def update
    if @todo.update(todo_params)
      render json: format_todo(@todo)
    else
      render json: { errors: @todo.errors.full_messages }, status: :unprocessable_entity
    end
  end
  
  # DELETE /api/v1/todos/:id
  def destroy
    @todo.destroy
    head :no_content
  end
  
  # POST /api/v1/todos/reorder
  def reorder
    todo_ids = params[:todo_ids] || []
    
    if todo_ids.present?
      todo_ids.each_with_index do |todo_id, index|
        todo = current_user.todos.find_by(id: todo_id)
        todo&.update_column(:position, index)
      end
    end
    
    @todos = current_user.todos.includes(:steps).ordered
    render json: @todos.map { |todo| format_todo(todo) }
  end
  
  private
  
  def set_todo
    @todo = current_user.todos.find(params[:id])
  end
  
  def todo_params
    params.require(:todo).permit(:title, :description, :completed, :position, :deferred)
  end
  
  def format_todo(todo)
    todo.as_json(include: {
      steps: {
        only: [:id, :title, :completed, :position, :created_at, :updated_at],
        methods: [:hashid]
      }
    }).merge({
      hashid: todo.hashid,
      completed_steps_count: todo.completed_steps_count,
      total_steps_count: todo.total_steps_count,
      progress_percentage: todo.progress_percentage
    })
  end
end

