#  loops through all 1099s and updates the filename to match the
#  new format.  This is a one-time script.

def update_1099_filenames
  Statement
    .includes(:account)
    .where(scope: 'tax_document')
    .each do |statement|
      account = statement.account
      date = statement.date
      statement.update(
        name: "#{date.year} 1099-INT (#{account.mask.to_s.rjust(4, '0')})"
      )
    end
end
