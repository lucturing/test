class ConvoCategory < ApplicationRecord
  belongs_to :convesation
  belongs_to :conversation_category
end
