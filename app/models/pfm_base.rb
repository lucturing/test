class PfmBase < ApplicationRecord
  self.abstract_class = true

  connects_to database: { writing: :pfm, reading: :pfm }
end