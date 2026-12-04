#import "@local/business-templates:0.5.1": invoice

#invoice(
  data: json("invoice.json"),
  company: json("/data/company.json"),
)
