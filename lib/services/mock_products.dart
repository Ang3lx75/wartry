import 'package:wartry/models/product.dart';

/// Dados falsos para construir a interface.
/// Quando ligares o Firebase, esta lista é substituída pelos produtos reais.
const List<Product> mockProducts = [
  Product(
    id: '1',
    name: 'T-shirt Oversize Preta',
    category: 'T-shirts',
    price: 19.90,
    sizes: ['S', 'M', 'L', 'XL'],
  ),
  Product(
    id: '2',
    name: 'T-shirt Básica Branca',
    category: 'T-shirts',
    price: 14.90,
    sizes: ['S', 'M', 'L'],
  ),
  Product(
    id: '3',
    name: 'Hoodie com Capuz Cinza',
    category: 'Hoodies',
    price: 39.90,
    sizes: ['M', 'L', 'XL'],
  ),
  Product(
    id: '4',
    name: 'Hoodie Zip Azul Marinho',
    category: 'Hoodies',
    price: 44.90,
    sizes: ['S', 'M', 'L', 'XL'],
  ),
  Product(
    id: '5',
    name: 'Calças Cargo Verde',
    category: 'Calças',
    price: 34.90,
    sizes: ['38', '40', '42', '44'],
  ),
  Product(
    id: '6',
    name: 'Jeans Retos Azul Claro',
    category: 'Calças',
    price: 29.90,
    sizes: ['38', '40', '42'],
  ),
  Product(
    id: '7',
    name: 'Sapatilhas Brancas',
    category: 'Sapatos',
    price: 49.90,
    sizes: ['39', '40', '41', '42', '43'],
  ),
  Product(
    id: '8',
    name: 'Boné Preto Ajustável',
    category: 'Acessórios',
    price: 12.90,
    sizes: ['Único'],
  ),
];
