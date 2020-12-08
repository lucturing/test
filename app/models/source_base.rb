class SourceBase < ApplicationRecord
  self.abstract_class = true

  connects_to database: { writing: :source, reading: :source }
end
