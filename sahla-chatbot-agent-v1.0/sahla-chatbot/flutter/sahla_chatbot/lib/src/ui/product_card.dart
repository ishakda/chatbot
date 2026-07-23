import 'package:flutter/material.dart';

import '../models.dart';

/// Horizontal scrollable row of product recommendation cards.
class ProductCardsRow extends StatelessWidget {
  final List<ProductCardData> products;
  final Color accentColor;
  final void Function(String productId)? onTap;

  const ProductCardsRow({
    super.key,
    required this.products,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 216,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) =>
            _ProductCard(product: products[index], accentColor: accentColor, onTap: onTap),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductCardData product;
  final Color accentColor;
  final void Function(String productId)? onTap;

  const _ProductCard({
    required this.product,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(product.id),
      child: Container(
        width: 150,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- Image ----
            SizedBox(
              height: 108,
              width: double.infinity,
              child: product.imageUrl == null || product.imageUrl!.isEmpty
                  ? _placeholder()
                  : Image.network(
                      product.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(),
                      loadingBuilder: (context, child, progress) =>
                          progress == null ? child : _placeholder(),
                    ),
            ),
            // ---- Info ----
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (product.rating != null)
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 14, color: Color(0xFFFFB300)),
                          const SizedBox(width: 2),
                          Text(
                            product.rating!.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                    const SizedBox(height: 2),
                    Text(
                      formatPrice(product.price, currency: product.currency),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: const Color(0xFFEDEFF3),
        child: const Center(
          child: Icon(Icons.shopping_bag_outlined,
              size: 32, color: Color(0xFFB0B7C3)),
        ),
      );
}
