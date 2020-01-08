# == Schema Information
#
# Table name: decryption_logs
#
#  id             :bigint           not null, primary key
#  decrypter_type :string           not null
#  field          :string           not null
#  notes          :string
#  result         :string
#  source_type    :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  decrypter_id   :integer          not null
#  source_id      :integer          not null
#
# Indexes
#
#  index_decryption_logs_on_decrypter_type_and_decrypter_id  (decrypter_type,decrypter_id)
#  index_decryption_logs_on_field                            (field)
#  index_decryption_logs_on_result                           (result)
#  index_decryption_logs_on_source_id_and_source_type        (source_id,source_type)
#

class DecryptionLog < ApplicationRecord
  belongs_to :decrypter, polymorphic: true, optional: true
  belongs_to :source, polymorphic: true, optional: true

  validates_presence_of :decrypter_id, :source_id, :source_type, :field

  scope :unauthorized, -> { where(result: 'unauthorized') }
  scope :authorized, -> { where(result: 'authorized') }

  before_destroy { |record| raise ImmutableError.new('DecryptionLogs cannot be destroyed') }

  def readonly?
    new_record? ? false : true
  end
end
