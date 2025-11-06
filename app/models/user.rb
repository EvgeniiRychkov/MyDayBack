class User < ApplicationRecord
  include Hashidable
  
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
         
  has_many :activities, dependent: :destroy
  has_many :title_users, dependent: :destroy
  has_many :titles, through: :title_users
  has_many :goals, dependent: :destroy
  has_many :todos, dependent: :destroy
end
