class PfmIdentity < PfmBase
  self.table_name = 'reportable_identities'

  belongs_to :source, polymorphic: true, optional: true
end