// Catalogo/estoque do ERP de varejo — dados sinteticos.
// Execute uma vez em uma base de teste vazia com mongosh.
const erp = db.getSiblingDB("erp_estoque");

if (!erp.getCollectionNames().includes("produtos")) {
  erp.createCollection("produtos", {
    validator: {
      $jsonSchema: {
        bsonType: "object",
        required: ["sku", "nome", "categoria", "preco", "estoque", "especificacoes"],
        properties: {
          sku: { bsonType: "string" },
          nome: { bsonType: "string" },
          categoria: { bsonType: "string" },
          preco: { bsonType: ["double", "int", "long", "decimal"], minimum: 0 },
          estoque: { bsonType: ["int", "long"], minimum: 0 },
          especificacoes: { bsonType: "object" }
        }
      }
    },
    validationLevel: "strict",
    validationAction: "error"
  });
}

erp.produtos.createIndex({ sku: 1 }, { unique: true, name: "sku_unico" });

erp.produtos.insertMany([
  {
    sku: "ELE-001",
    nome: "Smartphone Aurora X",
    categoria: "eletronicos",
    preco: 2499.9,
    estoque: 18,
    especificacoes: { telaPolegadas: 6.7, bateriaMah: 5000, memoriaGB: 256 }
  },
  {
    sku: "ELE-002",
    nome: "Liquidificador Vortex",
    categoria: "eletroportateis",
    preco: 349.9,
    estoque: 24,
    especificacoes: { potenciaW: 900, capacidadeLitros: 2, voltagem: "127V" }
  },
  {
    sku: "VEST-001",
    nome: "Camiseta basica",
    categoria: "vestuario",
    preco: 79.9,
    estoque: 45,
    especificacoes: { tamanho: "M", cor: "Azul", tecido: "Algodao" }
  },
  {
    sku: "VEST-002",
    nome: "Calca jeans reta",
    categoria: "vestuario",
    preco: 189.9,
    estoque: 16,
    especificacoes: { tamanho: "42", cor: "Azul", tecido: "Denim" }
  },
  {
    sku: "CASA-001",
    nome: "Cadeira Nativa",
    categoria: "moveis",
    preco: 499.0,
    estoque: 9,
    especificacoes: { material: "Madeira", suportaKg: 120, larguraCm: 48 }
  }
]);

print("Produtos inseridos:");
erp.produtos.find({}, { _id: 0 }).sort({ sku: 1 }).forEach(printjson);
