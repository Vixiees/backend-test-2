require 'json'

module JsonFormatter
  def self.success(data:, message: 'Success', status_code: 200)
    {
      success: true,
      status: status_code,
      message: message,
      data: data
    }
  end

  # Paginion can be added in the future if needed
  def self.collection(items: 1, message: 'Success', status_code: 200)
    {
      success: true,
      status: status_code,
      message: message,
      data: items
      # pagination: {
      #   total_items: items.size,
      #   total_pages: total_pages, 
      #   current_page: page,
      #   per_page: items.size
      # }
    }
  end

  def self.error(message:, status_code: 400, errors: nil)
    response = {
      success: false,
      status: status_code,
      message: message
    }
    response[:errors] = errors if errors.present?
    response
  end
end
