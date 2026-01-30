class Api::V1::TodosController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_todo, only: [:show, :update, :destroy]
  
  # GET /api/v1/todos
  def index
    @todos = current_user.todos.includes(:steps).ordered
    
    # Фильтруем удаленные, если колонка существует
    if Todo.column_names.include?('deleted')
      @todos = @todos.where(deleted: [false, nil])
    end
    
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
    # Проверяем, существует ли колонка deleted
    if @todo.class.column_names.include?('deleted')
      @todo.update_column(:deleted, true)
    else
      # Если колонка еще не создана, удаляем физически
      @todo.destroy
    end
    head :no_content
  end

  # GET /api/v1/todos/deleted
  def deleted
    # Проверяем, существует ли колонка deleted
    if Todo.column_names.include?('deleted')
      @todos = current_user.todos.where(deleted: true).includes(:steps).ordered
    else
      # Если колонка еще не создана, возвращаем пустой массив
      @todos = []
    end
    
    render json: @todos.map { |todo| format_todo(todo) }
  end

  # POST /api/v1/todos/:id/restore
  def restore
    # Проверяем, существует ли колонка deleted
    if Todo.column_names.include?('deleted')
      @todo = current_user.todos.where(deleted: true).find(params[:id])
      @todo.update_column(:deleted, false)
      render json: format_todo(@todo)
    else
      render json: { error: 'Restore not available' }, status: :not_found
    end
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
    # Если колонка deleted существует и todo удален, выбрасываем ошибку
    if Todo.column_names.include?('deleted') && @todo.respond_to?(:deleted?) && @todo.deleted?
      raise ActiveRecord::RecordNotFound
    end
  end
  
  def todo_params
    params.require(:todo).permit(:title, :description, :completed, :position, :deferred, :deleted)
  end
  
  def format_todo(todo)
    steps_ordered = todo.steps.order(:position, :created_at).map do |step|
      {
        id: step.id,
        title: step.title,
        completed: step.completed,
        position: step.position,
        created_at: step.created_at,
        updated_at: step.updated_at,
        hashid: step.hashid
      }
    end
    
    todo.as_json.merge({
      steps: steps_ordered,
      hashid: todo.hashid,
      completed_steps_count: todo.completed_steps_count,
      total_steps_count: todo.total_steps_count,
      progress_percentage: todo.progress_percentage
    })
  end
end

