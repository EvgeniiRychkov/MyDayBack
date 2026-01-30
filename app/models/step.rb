class Step < ApplicationRecord
  include Hashidable
  
  belongs_to :todo
  
  validates :title, presence: true
  
  scope :ordered, -> { order(:position, :created_at) }
  
  # Автоматически обновляем статус todo при изменении статуса шага
  after_update :update_todo_status
  
  def update_todo_status
    todo.update_completion_status
  end
end














