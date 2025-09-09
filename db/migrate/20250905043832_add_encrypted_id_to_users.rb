class AddEncryptedIdToUsers < ActiveRecord::Migration[8.0]
  def up
    add_column :users, :encrypted_id, :string
    add_index :users, :encrypted_id, unique: true
    
    # Генерируем зашифрованные ID для существующих пользователей
    User.find_each do |user|
      user.update_column(:encrypted_id, generate_encrypted_id)
    end
  end

  def down
    remove_index :users, :encrypted_id
    remove_column :users, :encrypted_id
  end

  private

  def generate_encrypted_id
    # Генерируем случайную строку из 8 символов (буквы и цифры)
    SecureRandom.alphanumeric(8)
  end
end
