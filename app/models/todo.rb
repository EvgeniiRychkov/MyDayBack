class Todo < ApplicationRecord
  include Hashidable
  
  belongs_to :user
  has_many :steps, dependent: :destroy
  
  validates :title, presence: true
  
  scope :incomplete, -> { where(completed: false) }
  scope :completed, -> { where(completed: true) }
  scope :deferred, -> { where(deferred: true) }
  scope :active, -> { where(deferred: false) }
  scope :deleted, -> { where(deleted: true) }
  scope :not_deleted, -> { where(deleted: [false, nil]) }
  scope :ordered, -> { order(:position, :created_at) }
  
  # Автоматически помечаем todo как выполненный, если все шаги выполнены
  after_update :update_completion_status
  
  def update_completion_status
    if steps.any? && steps.all? { |step| step.completed? }
      update_column(:completed, true) unless completed?
    elsif steps.any? && steps.any? { |step| !step.completed? }
      update_column(:completed, false) if completed?
    end
  end
  
  def completed_steps_count
    steps.where(completed: true).count
  end
  
  def total_steps_count
    steps.count
  end
  
  def progress_percentage
    return 0 if total_steps_count.zero?
    ((completed_steps_count.to_f / total_steps_count) * 100).round(2)
  end
end









