#import "@local/business-templates:0.7.2": invoice

#invoice(
  data: json("invoice.json"),
  company: json("/data/company.json"),
)
