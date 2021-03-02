class TranReplica < Tran
  self.table_name = 'trans'

  unless Rails.env.test?
    connects_to database: { writing: :primary, reading: :primary_replica }
  end
end
