class RemoveGenderAndAgeFromUsers < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :gender, :string
    remove_column :users, :age_decade, :integer
  end
end
