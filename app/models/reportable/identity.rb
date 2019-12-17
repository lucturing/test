class Reportable::Identity < PfmBase
  self.table_name = 'reportable_identities'

  belongs_to :source, polymorphic: true, optional: true
  has_many :reportable_events, class_name: 'Reportable::Event', foreign_key: :reportable_identity_id

  scope :users, -> { where(source_type: 'User') }
end